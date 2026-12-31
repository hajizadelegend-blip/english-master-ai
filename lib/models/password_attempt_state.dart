/// Domain rules for password-login throttling.
///
/// Persist and enforce this state on a trusted backend using an atomic update.
/// This in-memory value object is not a security boundary and must never be
/// used as the only protection against password guessing.
class PasswordAttemptState {
  const PasswordAttemptState({
    this.failedAttempts = 0,
    this.lockedUntil,
    this.ownerAlertRequired = false,
  }) : assert(failedAttempts >= 0),
       assert(!ownerAlertRequired || failedAttempts >= lockThreshold);

  final int failedAttempts;
  final DateTime? lockedUntil;
  final bool ownerAlertRequired;

  static const int lockThreshold = 15;

  /// Number of consecutive failures remaining before the next lock.
  int get remainingAttempts =>
      failedAttempts >= lockThreshold ? 0 : lockThreshold - failedAttempts;

  bool isLockedAt(DateTime now) =>
      lockedUntil != null && now.isBefore(lockedUntil!);

  /// Remaining lock time, or zero when the account is not currently locked.
  Duration lockRemainingAt(DateTime now) {
    if (!isLockedAt(now)) return Duration.zero;
    return lockedUntil!.difference(now);
  }

  PasswordAttemptState recordFailure({
    required DateTime now,
    required Duration lockDuration,
  }) {
    if (lockDuration <= Duration.zero) {
      throw ArgumentError.value(lockDuration, 'lockDuration');
    }
    if (isLockedAt(now)) return this;

    final nextAttempts = failedAttempts + 1;
    if (nextAttempts >= lockThreshold) {
      return PasswordAttemptState(
        failedAttempts: nextAttempts,
        lockedUntil: now.add(lockDuration),
        ownerAlertRequired: true,
      );
    }
    return PasswordAttemptState(failedAttempts: nextAttempts);
  }

  /// Call only after successful server-side identity verification.
  PasswordAttemptState resetAfterVerifiedLogin() =>
      const PasswordAttemptState();

  /// The Owner may clear a lock only after a separate identity-verification
  /// workflow succeeds. This method represents that completed workflow.
  PasswordAttemptState unlockAfterIdentityVerified() =>
      const PasswordAttemptState();
}
