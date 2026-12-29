import 'package:firebase_auth/firebase_auth.dart';

import '../models/authenticated_user.dart';
import 'auth_service.dart';

/// Firebase-backed implementation of [AuthService].
///
/// The host application must initialize Firebase before constructing this
/// service. Keep [UnconfiguredAuthService] as the app default until generated
/// Firebase options and platform configuration have been added.
class FirebaseAuthService implements AuthService {
  FirebaseAuthService(this._auth);

  final FirebaseAuth _auth;

  AuthenticatedUser? _mapUser(User? user) {
    if (user == null) return null;
    return AuthenticatedUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      emailVerified: user.emailVerified,
    );
  }

  @override
  AuthenticatedUser? get currentUser => _mapUser(_auth.currentUser);

  @override
  Stream<AuthenticatedUser?> get authStateChanges =>
      _auth.authStateChanges().map(_mapUser);

  @override
  Future<AuthenticatedUser> registerWithEmail({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw const AuthServiceException(
        'Firebase did not return a user after registration.',
      );
    }

    final displayName = '${firstName.trim()} ${lastName.trim()}'.trim();
    if (displayName.isNotEmpty) {
      await user.updateDisplayName(displayName);
      await user.reload();
    }

    final refreshedUser = _auth.currentUser;
    if (refreshedUser == null) {
      throw const AuthServiceException(
        'The newly created Firebase session is no longer available.',
      );
    }
    return _mapUser(refreshedUser)!;
  }

  @override
  Future<AuthenticatedUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw const AuthServiceException(
        'Firebase did not return a user after sign-in.',
      );
    }
    await user.reload();
    final refreshedUser = _auth.currentUser;
    if (refreshedUser == null) {
      throw const AuthServiceException(
        'The Firebase session is no longer available.',
      );
    }
    return _mapUser(refreshedUser)!;
  }

  @override
  Future<AuthenticatedUser> signInWithGoogle() async {
    final provider = GoogleAuthProvider();
    final credential = await _auth.signInWithProvider(provider);
    final user = credential.user;
    if (user == null) {
      throw const AuthServiceException(
        'Firebase did not return a user after Google sign-in.',
      );
    }
    await user.reload();
    final refreshedUser = _auth.currentUser;
    if (refreshedUser == null) {
      throw const AuthServiceException(
        'The Firebase session is no longer available.',
      );
    }
    return _mapUser(refreshedUser)!;
  }

  @override
  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthServiceException(
        'A signed-in Firebase user is required to verify an email address.',
      );
    }
    if (!user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  @override
  Future<void> signOut() => _auth.signOut();
}

/// Raised when Firebase returns an impossible or incomplete auth result.
class AuthServiceException implements Exception {
  const AuthServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}
