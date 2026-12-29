import 'package:flutter/material.dart';

import 'models/authenticated_user.dart';
import 'screens/auth_screen.dart';
import 'screens/learning_start_screen.dart';
import 'screens/main_dashboard.dart';
import 'services/auth_service.dart';

void main() {
  runApp(const EnglishMasterAI());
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
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3478E5)),
        useMaterial3: true,
      ),
      home: AppSessionRouter(authService: authService),
    );
  }
}

/// Routes only after the injected identity provider returns a user.
/// The default provider is deliberately unconfigured and never creates a
/// session, so the app remains on the authentication screen until configured.
class AppSessionRouter extends StatefulWidget {
  const AppSessionRouter({super.key, required this.authService});

  final AuthService authService;

  @override
  State<AppSessionRouter> createState() => _AppSessionRouterState();
}

class _AppSessionRouterState extends State<AppSessionRouter> {
  late AuthenticatedUser? _user = widget.authService.currentUser;

  void _onAuthenticated(AuthenticatedUser user) {
    setState(() => _user = user);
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
            builder: (_) => MainDashboard(userKey: user.storageKey),
          ),
        );
      },
    );
  }
}
