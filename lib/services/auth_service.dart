import '../models/authenticated_user.dart';

/// Contract for a real identity provider (for example Firebase Auth).
/// Implementations must validate credentials with the provider and must never
/// infer roles from an email address supplied by the client.
abstract interface class AuthService {
  /// Current provider session snapshot, available during app startup.
  AuthenticatedUser? get currentUser;

  /// Emits provider session changes, including sign-in and sign-out events.
  /// A Firebase adapter should expose authStateChanges() mapped to this type.
  Stream<AuthenticatedUser?> get authStateChanges;

  Future<AuthenticatedUser> registerWithEmail({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
  });

  Future<AuthenticatedUser> signInWithEmail({
    required String email,
    required String password,
  });

  Future<AuthenticatedUser> signInWithGoogle();

  /// Sends a verification email for the currently authenticated provider user.
  Future<void> sendEmailVerification();

  /// Requests a provider-managed password reset email for the given address.
  Future<void> sendPasswordResetEmail({required String email});

  Future<void> signOut();
}

/// Safe default until a real provider is configured for this application.
/// It deliberately fails closed: no fake session or successful login is made.
class UnconfiguredAuthService implements AuthService {
  const UnconfiguredAuthService();

  AuthNotConfiguredException _error() => const AuthNotConfiguredException();

  @override
  AuthenticatedUser? get currentUser => null;

  @override
  Stream<AuthenticatedUser?> get authStateChanges =>
      const Stream<AuthenticatedUser?>.empty();

  @override
  Future<AuthenticatedUser> registerWithEmail({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
  }) async => throw _error();

  @override
  Future<AuthenticatedUser> signInWithEmail({
    required String email,
    required String password,
  }) async => throw _error();

  @override
  Future<AuthenticatedUser> signInWithGoogle() async => throw _error();

  @override
  Future<void> sendEmailVerification() async => throw _error();

  @override
  Future<void> sendPasswordResetEmail({required String email}) async =>
      throw _error();

  @override
  Future<void> signOut() async => throw _error();
}

class AuthNotConfiguredException implements Exception {
  const AuthNotConfiguredException();

  @override
  String toString() =>
      'Authentication provider is not configured. No session was created.';
}
