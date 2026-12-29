import 'package:flutter_test/flutter_test.dart';
import 'package:english_master_ai/models/authenticated_user.dart';
import 'package:english_master_ai/services/auth_service.dart';

void main() {
  group('AuthenticatedUser', () {
    test('uses the provider UID as the stable storage key', () {
      final user = AuthenticatedUser(
        uid: ' provider-user-42 ',
        email: 'person@example.com',
      );

      expect(user.uid, 'provider-user-42');
      expect(user.storageKey, 'provider-user-42');
      expect(user.storageKey, isNot(user.email));
    });

    test('rejects an empty provider UID', () {
      expect(
        () => AuthenticatedUser(uid: '  ', email: 'person@example.com'),
        throwsArgumentError,
      );
    });
  });

  group('UnconfiguredAuthService', () {
    const service = UnconfiguredAuthService();

    test('does not expose a current session or emit a fake session', () async {
      expect(service.currentUser, isNull);
      await expectLater(service.authStateChanges, emitsDone);
    });

    test('fails closed for email registration and sign in', () async {
      await expectLater(
        service.registerWithEmail(
          email: 'person@example.com',
          password: 'not-a-real-password',
          firstName: 'A',
          lastName: 'User',
        ),
        throwsA(isA<AuthNotConfiguredException>()),
      );
      await expectLater(
        service.signInWithEmail(
          email: 'person@example.com',
          password: 'not-a-real-password',
        ),
        throwsA(isA<AuthNotConfiguredException>()),
      );
    });

    test('fails closed for email verification, reset, Google sign in and sign out', () async {
      await expectLater(
        service.sendEmailVerification(),
        throwsA(isA<AuthNotConfiguredException>()),
      );
      await expectLater(
        service.sendPasswordResetEmail(email: 'person@example.com'),
        throwsA(isA<AuthNotConfiguredException>()),
      );
      await expectLater(
        service.signInWithGoogle(),
        throwsA(isA<AuthNotConfiguredException>()),
      );
      await expectLater(
        service.signOut(),
        throwsA(isA<AuthNotConfiguredException>()),
      );
    });
  });
}
