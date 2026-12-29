import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';
import 'models/authenticated_user.dart';
import 'screens/auth_screen.dart';
import 'screens/learning_start_screen.dart';
import 'screens/main_dashboard.dart';
import 'screens/placement_assessment_screen.dart';
import 'services/auth_service.dart';
import 'services/firebase_auth_service.dart';
import 'services/firebase_callable_progress_repository.dart';

const bool _enableCloudLearningProgress = bool.fromEnvironment(
  'ENABLE_CLOUD_LEARNING_PROGRESS',
  defaultValue: false,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    runApp(EnglishMasterAI(
      authService: FirebaseAuthService(FirebaseAuth.instance),
    ));
  } catch (error, stackTrace) {
    debugPrint('English Master startup failed: $error');
    debugPrintStack(stackTrace: stackTrace);
    runApp(EnglishMasterAI(startupError: error.toString()));
  }
}

class EnglishMasterAI extends StatelessWidget {
  const EnglishMasterAI({
    super.key,
    this.authService = const UnconfiguredAuthService(),
    this.startupError,
  });

  final AuthService authService;
  final String? startupError;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'English Master AI',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE2A52B),
          primary: const Color(0xFFC88918),
          secondary: const Color(0xFF80552B),
          surface: const Color(0xFFFFFCF4),
        ),
        useMaterial3: true,
      ),
      home: startupError == null
          ? AppSessionRouter(authService: authService)
          : StartupErrorScreen(error: startupError!),
    );
  }
}

/// Routes verified provider sessions and remembers completed placement tests
/// separately for each immutable provider UID.
class AppSessionRouter extends StatefulWidget {
  const AppSessionRouter({super.key, required this.authService});

  final AuthService authService;

  @override
  State<AppSessionRouter> createState() => _AppSessionRouterState();
}

class _AppSessionRouterState extends State<AppSessionRouter> {
  late AuthenticatedUser? _user = _verifiedUser(widget.authService.currentUser);
  StreamSubscription<AuthenticatedUser?>? _authSubscription;
  bool _placementLoading = true;
  bool _placementCompleted = false;

  AuthenticatedUser? _verifiedUser(AuthenticatedUser? user) =>
      user?.emailVerified == true ? user : null;

  String _placementKey(AuthenticatedUser user) =>
      'english_master_placement_completed_${user.storageKey}';

  @override
  void initState() {
    super.initState();
    _loadPlacementStatus(_user);
    _authSubscription = widget.authService.authStateChanges.listen(
      _onAuthStateChanged,
      onError: (_) {
        // Keep the last known UI state; provider errors must not invent a session.
      },
    );
  }

  Future<void> _loadPlacementStatus(AuthenticatedUser? user) async {
    if (user == null) {
      if (mounted) {
        setState(() {
          _placementCompleted = false;
          _placementLoading = false;
        });
      }
      return;
    }
    if (mounted) setState(() => _placementLoading = true);
    try {
      final preferences = await SharedPreferences.getInstance();
      final completed = preferences.getBool(_placementKey(user)) ?? false;
      if (!mounted || _user?.uid != user.uid) return;
      setState(() {
        _placementCompleted = completed;
        _placementLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _placementCompleted = false;
        _placementLoading = false;
      });
    }
  }

  void _onAuthStateChanged(AuthenticatedUser? user) {
    if (!mounted) return;
    final verifiedUser = _verifiedUser(user);
    if (verifiedUser == null && _user != null) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
    setState(() {
      _user = verifiedUser;
      _placementLoading = verifiedUser != null;
      _placementCompleted = false;
    });
    _loadPlacementStatus(verifiedUser);
  }

  void _onAuthenticated(AuthenticatedUser user) {
    if (!user.emailVerified) return;
    setState(() {
      _user = user;
      _placementLoading = true;
      _placementCompleted = false;
    });
    _loadPlacementStatus(user);
  }

  Future<void> _startFromZero(AuthenticatedUser user) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setBool(_placementKey(user), true);
      if (!saved) throw StateError('Learning start could not be saved.');
      if (!mounted || _user?.uid != user.uid) return;
      setState(() {
        _placementCompleted = true;
        _placementLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your learning choice could not be saved. Please try again.'),
        ),
      );
    }
  }

  Future<void> _onPlacementCompleted(
    AuthenticatedUser user,
    PlacementResult result,
  ) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final correctSaved = await preferences.setInt(
        'english_master_placement_correct_${user.storageKey}',
        result.correct,
      );
      final totalSaved = await preferences.setInt(
        'english_master_placement_total_${user.storageKey}',
        result.total,
      );
      final levelSaved = await preferences.setString(
        'english_master_placement_level_${user.storageKey}',
        result.estimatedLevel,
      );
      if (!correctSaved || !totalSaved || !levelSaved) {
        throw StateError('Placement result could not be saved.');
      }
      final saved = await preferences.setBool(_placementKey(user), true);
      if (!saved) throw StateError('Placement result could not be saved.');
      if (!mounted || _user?.uid != user.uid) return;
      setState(() {
        _placementCompleted = true;
        _placementLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your result could not be saved. Please try again.'),
        ),
      );
    }
  }

  Future<void> _signOut() async {
    try {
      await widget.authService.signOut();
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      setState(() {
        _user = null;
        _placementCompleted = false;
        _placementLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('خروج انجام نشد؛ دوباره تلاش کن.')),
      );
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    if (user == null) {
      return AuthScreen(
        authService: widget.authService,
        onAuthenticated: _onAuthenticated,
      );
    }
    if (_placementLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_placementCompleted) {
      return MainDashboard(
        userKey: user.storageKey,
        onSignOut: _signOut,
        useCloudAssessment: _enableCloudLearningProgress,
        progressRepositoryFactory: _enableCloudLearningProgress
            ? (_) => FirebaseCallableProgressRepository.open()
            : null,
      );
    }

    return LearningStartScreen(
      onStartFromZero: () => _startFromZero(user),
      onPlacementCompleted: (result) => _onPlacementCompleted(user, result),
    );
  }
}

class StartupErrorScreen extends StatelessWidget {
  const StartupErrorScreen({super.key, required this.error});

  final String error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFCF4),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      size: 56, color: Color(0xFFC88918)),
                  const SizedBox(height: 16),
                  const Text(
                    'English Master AI',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'برنامه در راه‌اندازی سرویس موردنیاز با مشکل روبه‌رو شد. '
                    'این صفحه خطا را نشان می‌دهد تا برنامه سفید نماند.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  SelectableText(
                    error,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
