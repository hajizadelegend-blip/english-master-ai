/// Identity returned by a trusted authentication provider.
///
/// The provider's immutable subject/UID is the only supported storage key.
/// Email addresses are mutable profile attributes and must never identify a
/// user's private progress or authorization record.
class AuthenticatedUser {
  AuthenticatedUser({
    required String uid,
    required this.email,
    this.displayName,
    this.emailVerified = false,
  }) : uid = _requireUid(uid);

  final String uid;
  final String? email;
  final String? displayName;
  final bool emailVerified;

  /// Stable, provider-issued key for per-user records.
  String get storageKey => uid;

  static String _requireUid(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(value, 'uid', 'Provider UID must not be empty.');
    }
    return normalized;
  }
}
