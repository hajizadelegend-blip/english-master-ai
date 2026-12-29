import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'models/authenticated_user.dart';
import 'screens/auth_screen.dart';
import 'screens/learning_start_screen.dart';
import 'screens/main_dashboard.dart';
import 'services/auth_service.dart';
import 'services/firebase_auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(EnglishMasterAI(
    authService: FirebaseAuthService(FirebaseAuth.instance),
  ));
}

class EnglishMasterAI extends StatelessWidget {
  const EnglishMasterAI({
    super.key,
    this.authService = const UnconfiguredAuthService(),
  });

  final AuthService authService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'English Master AI',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF153A6B)),
        useMaterial3: true,
      ),
      home: AppSessionRouter(authService: authService),
    );
  }
}

/// Routes from the provider's session snapshot and subsequent session events.
class AppSessionRouter extends StatefulWidget {
  const AppSessionRouter({super.key, required this.authService});

  final AuthService authService;

  @override
  State<AppSessionRouter> createState() => _AppSessionRouterState();
}

class _AppSessionRouterState extends State<AppSessionRouter> {
  late AuthenticatedUser? _user = _verifiedUser(widget.authService.currentUser);

  AuthenticatedUser? _verifiedUser(AuthenticatedUser? user) =>
      user?.emailVerified == true ? user : null;
  StreamSubscription<AuthenticatedUser?>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _authSubscription = widget.authService.authStateChanges.listen(
      _onAuthStateChanged,
      onError: (_) {
        // Keep the last known UI state; provider errors must not invent a session.
      },
    );
  }

  void _onAuthStateChanged(AuthenticatedUser? user) {
    if (!mounted) return;
    final verifiedUser = _verifiedUser(user);
    if (verifiedUser == null && _user != null) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
    setState(() => _user = verifiedUser);
  }

  void _onAuthenticated(AuthenticatedUser user) {
    if (user.emailVerified) {
      setState(() => _user = user);
    }
  }

  Future<void> _signOut() async {
    try {
      await widget.authService.signOut();
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      setState(() => _user = null);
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

    return LearningStartScreen(
      onStartFromZero: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => MainDashboard(
              userKey: user.storageKey,
              onSignOut: _signOut,
            ),
          ),
        );
      },
      onPlacementCompleted: (_) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => MainDashboard(
              userKey: user.storageKey,
              onSignOut: _signOut,
            ),
          ),
        );
      },
    );
  }
}
