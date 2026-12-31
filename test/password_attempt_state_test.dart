import 'package:flutter_test/flutter_test.dart';

import 'package:english_master_ai/models/password_attempt_state.dart';

void main() {
  final now = DateTime.utc(2026, 12, 29);

  test('15th failed password attempt locks and requests Owner alert', () {
    var state = const PasswordAttemptState();
    for (var attempt = 0; attempt < 14; attempt++) {
      state = state.recordFailure(
        now: now,
        lockDuration: const Duration(minutes: 20),
      );
    }
    expect(state.failedAttempts, 14);
    expect(state.isLockedAt(now), isFalse);
    expect(state.ownerAlertRequired, isFalse);

    state = state.recordFailure(
      now: now,
      lockDuration: const Duration(minutes: 20),
    );
    expect(state.failedAttempts, 15);
    expect(state.isLockedAt(now), isTrue);
    expect(state.ownerAlertRequired, isTrue);
    expect(state.isLockedAt(now.add(const Duration(minutes: 20))), isFalse);
  });

  test('further attempts do not extend an active lock', () {
    var state = const PasswordAttemptState();
    for (var attempt = 0; attempt < 15; attempt++) {
      state = state.recordFailure(
        now: now,
        lockDuration: const Duration(minutes: 20),
      );
    }
    final lockedUntil = state.lockedUntil;
    final next = state.recordFailure(
      now: now.add(const Duration(minutes: 2)),
      lockDuration: const Duration(hours: 1),
    );
    expect(next.lockedUntil, lockedUntil);
    expect(next.failedAttempts, 15);
  });

  test('verified login and verified unlock reset the attempt state', () {
    var state = const PasswordAttemptState();
    for (var attempt = 0; attempt < 15; attempt++) {
      state = state.recordFailure(
        now: now,
        lockDuration: const Duration(minutes: 20),
      );
    }

    expect(state.resetAfterVerifiedLogin().failedAttempts, 0);
    expect(state.unlockAfterIdentityVerified().isLockedAt(now), isFalse);
  });

  test('reports remaining attempts and lock duration accurately', () {
    var state = const PasswordAttemptState();
    expect(state.remainingAttempts, 15);
    expect(state.lockRemainingAt(now), Duration.zero);

    for (var attempt = 0; attempt < 14; attempt++) {
      state = state.recordFailure(
        now: now,
        lockDuration: const Duration(minutes: 20),
      );
    }
    expect(state.remainingAttempts, 1);

    state = state.recordFailure(
      now: now,
      lockDuration: const Duration(minutes: 20),
    );
    expect(state.remainingAttempts, 0);
    expect(
      state.lockRemainingAt(now.add(const Duration(minutes: 5))),
      const Duration(minutes: 15),
    );
    expect(
      state.lockRemainingAt(now.add(const Duration(minutes: 20))),
      Duration.zero,
    );
  });

  test('rejects zero or negative lock durations', () {
    expect(
      () => const PasswordAttemptState().recordFailure(
        now: now,
        lockDuration: Duration.zero,
      ),
      throwsArgumentError,
    );
  });
}
