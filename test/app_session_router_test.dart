import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:english_master_ai/main.dart';
import 'package:english_master_ai/models/authenticated_user.dart';
import 'package:english_master_ai/screens/auth_screen.dart';
import 'package:english_master_ai/screens/learning_start_screen.dart';
import 'package:english_master_ai/screens/main_dashboard.dart';
import 'package:english_master_ai/services/auth_service.dart';

class _RouterAuthService implements AuthService {
  AuthenticatedUser? _user;

  @override
  AuthenticatedUser? get currentUser => _user;

  @override
  Future<AuthenticatedUser> registerWithEmail({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
  }) async {
    return _user = AuthenticatedUser(
      uid: 'stable-router-user',
      email: email,
      displayName: '$firstName $lastName',
      emailVerified: true,
    );
  }

  @override
  Future<AuthenticatedUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return _user = AuthenticatedUser(
      uid: 'stable-router-user',
      email: email,
      emailVerified: true,
    );
  }

  @override
  Future<AuthenticatedUser> signInWithGoogle() async {
    return _user = AuthenticatedUser(
      uid: 'google-router-user',
      email: 'google@example.com',
      emailVerified: true,
    );
  }

  @override
  Future<void> signOut() async {
    _user = null;
  }
  testWidgets('sign out clears the session and returns to auth screen',
      (tester) async {
    final service = _RouterAuthService();
    await tester.pumpWidget(MaterialApp(
      home: AppSessionRouter(authService: service),
    ));

    await tester.enterText(find.byType(TextFormField).at(0), 'Mina');
    await tester.enterText(find.byType(TextFormField).at(1), 'Karimi');
    await tester.enterText(find.byType(TextFormField).at(2), 'mina@example.com');
    await tester.enterText(find.byType(TextFormField).at(3), 'secure-pass-123');
    await tester.ensureVisible(find.text('ساخت حساب').last);
    await tester.tap(find.text('ساخت حساب').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start from zero'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Setting'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(service.currentUser, isNull);
    expect(find.byType(AuthScreen), findsOneWidget);
  });

}

void main() {
  testWidgets('signed-out app starts at registration screen', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: AppSessionRouter(authService: _RouterAuthService()),
    ));

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.byType(LearningStartScreen), findsNothing);
  });

  testWidgets('successful authentication routes to learning choices',
      (tester) async {
    final service = _RouterAuthService();
    await tester.pumpWidget(MaterialApp(
      home: AppSessionRouter(authService: service),
    ));

    await tester.enterText(find.byType(TextFormField).at(0), 'Mina');
    await tester.enterText(find.byType(TextFormField).at(1), 'Karimi');
    await tester.enterText(find.byType(TextFormField).at(2), 'mina@example.com');
    await tester.enterText(find.byType(TextFormField).at(3), 'secure-pass-123');
    await tester.ensureVisible(find.text('ساخت حساب').last);
    await tester.tap(find.text('ساخت حساب').last);
    await tester.pumpAndSettle();

    expect(find.byType(LearningStartScreen), findsOneWidget);
    expect(find.byType(AuthScreen), findsNothing);

    await tester.ensureVisible(find.text('Start from zero'));
    await tester.tap(find.text('Start from zero'));
    await tester.pumpAndSettle();

    expect(find.byType(MainDashboard), findsOneWidget);
  });
}
