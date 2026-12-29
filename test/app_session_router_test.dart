import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:english_master_ai/main.dart';
import 'package:english_master_ai/models/authenticated_user.dart';
import 'package:english_master_ai/screens/auth_screen.dart';
import 'package:english_master_ai/screens/learning_start_screen.dart';
import 'package:english_master_ai/screens/main_dashboard.dart';
import 'package:english_master_ai/services/auth_service.dart';

class _RouterAuthService implements AuthService {
  _RouterAuthService({AuthenticatedUser? initialUser}) : _user = initialUser;

  AuthenticatedUser? _user;
  final StreamController<AuthenticatedUser?> _changes =
      StreamController<AuthenticatedUser?>.broadcast(sync: true);

  @override
  AuthenticatedUser? get currentUser => _user;

  @override
  Stream<AuthenticatedUser?> get authStateChanges => _changes.stream;

  void simulateProviderSignOut() {
    _user = null;
    _changes.add(null);
  }

  @override
  Future<AuthenticatedUser> registerWithEmail({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
  }) async {
    final user = AuthenticatedUser(
      uid: 'stable-router-user',
      email: email,
      displayName: '$firstName $lastName',
      emailVerified: true,
    );
    _user = user;
    _changes.add(user);
    return user;
  }

  @override
  Future<AuthenticatedUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final user = AuthenticatedUser(
      uid: 'stable-router-user',
      email: email,
      emailVerified: true,
    );
    _user = user;
    _changes.add(user);
    return user;
  }

  @override
  Future<AuthenticatedUser> signInWithGoogle() async {
    final user = AuthenticatedUser(
      uid: 'google-router-user',
      email: 'google@example.com',
      emailVerified: true,
    );
    _user = user;
    _changes.add(user);
    return user;
  }

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {}

  @override
  Future<void> signOut() async {
    simulateProviderSignOut();
  }

  Future<void> dispose() => _changes.close();
}

Future<void> _register(WidgetTester tester) async {
  await tester.enterText(find.byType(TextFormField).at(0), 'Mina');
  await tester.enterText(find.byType(TextFormField).at(1), 'Karimi');
  await tester.enterText(find.byType(TextFormField).at(2), 'mina@example.com');
  await tester.enterText(find.byType(TextFormField).at(3), 'secure-pass-123');
  await tester.ensureVisible(find.text('ساخت حساب').last);
  await tester.tap(find.text('ساخت حساب').last);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });
  testWidgets('signed-out app starts at registration screen', (tester) async {
    final service = _RouterAuthService();
    await tester.pumpWidget(MaterialApp(
      home: AppSessionRouter(authService: service),
    ));

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.byType(LearningStartScreen), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await service.dispose();
  });

  testWidgets('restores an existing provider session at startup',
      (tester) async {
    final service = _RouterAuthService(
      initialUser: AuthenticatedUser(
        uid: 'restored-user',
        email: 'restore@example.com',
        emailVerified: true,
      ),
    );
    await tester.pumpWidget(MaterialApp(
      home: AppSessionRouter(authService: service),
    ));
    await tester.pumpAndSettle();

    expect(find.byType(LearningStartScreen), findsOneWidget);
    expect(find.byType(AuthScreen), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await service.dispose();
  });


  testWidgets('restores completed placement directly to dashboard', (tester) async {
    await SharedPreferences.getInstance().then((prefs) =>
        prefs.setBool('english_master_placement_completed_placement-user', true));
    final service = _RouterAuthService(
      initialUser: AuthenticatedUser(
        uid: 'placement-user',
        email: 'placement@example.com',
        emailVerified: true,
      ),
    );
    await tester.pumpWidget(MaterialApp(
      home: AppSessionRouter(authService: service),
    ));
    await tester.pumpAndSettle();

    expect(find.byType(MainDashboard), findsOneWidget);
    expect(find.byType(LearningStartScreen), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await service.dispose();
  });

  testWidgets('does not restore an unverified provider session', (tester) async {
    final service = _RouterAuthService(
      initialUser: AuthenticatedUser(
        uid: 'unverified-user',
        email: 'unverified@example.com',
        emailVerified: false,
      ),
    );
    await tester.pumpWidget(MaterialApp(
      home: AppSessionRouter(authService: service),
    ));

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.byType(LearningStartScreen), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await service.dispose();
  });

  testWidgets('successful authentication routes to learning choices',
      (tester) async {
    final service = _RouterAuthService();
    await tester.pumpWidget(MaterialApp(
      home: AppSessionRouter(authService: service),
    ));

    await _register(tester);

    expect(find.byType(LearningStartScreen), findsOneWidget);
    expect(find.byType(AuthScreen), findsNothing);

    await tester.ensureVisible(find.text('Start from zero'));
    await tester.tap(find.text('Start from zero'));
    await tester.pumpAndSettle();

    expect(find.byType(MainDashboard), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await service.dispose();
  });

  testWidgets('provider sign-out event returns app to auth screen',
      (tester) async {
    final service = _RouterAuthService(
      initialUser: AuthenticatedUser(
        uid: 'session-user',
        email: 'session@example.com',
      ),
    );
    await tester.pumpWidget(MaterialApp(
      home: AppSessionRouter(authService: service),
    ));

    service.simulateProviderSignOut();
    await tester.pumpAndSettle();

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.byType(LearningStartScreen), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await service.dispose();
  });

  testWidgets('sign out clears the session and returns to auth screen',
      (tester) async {
    final service = _RouterAuthService();
    await tester.pumpWidget(MaterialApp(
      home: AppSessionRouter(authService: service),
    ));

    await _register(tester);

    await tester.tap(find.text('Start from zero'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Setting'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(service.currentUser, isNull);
    expect(find.byType(AuthScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await service.dispose();
  });
}
