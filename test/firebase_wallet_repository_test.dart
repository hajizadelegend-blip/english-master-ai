import 'package:flutter_test/flutter_test.dart';
import 'package:english_master_ai/services/firebase_wallet_repository.dart';

void main() {
  test('parses valid server wallet snapshots', () {
    final balance = CloudWalletBalance.fromCallableData({
      'hearts': 3,
      'gems': 42,
    });
    expect(balance.hearts, 3);
    expect(balance.gems, 42);
  });

  test('rejects malformed or out-of-range wallet snapshots', () {
    expect(
      () => CloudWalletBalance.fromCallableData(null),
      throwsFormatException,
    );
    expect(
      () => CloudWalletBalance.fromCallableData({'hearts': 6, 'gems': 10}),
      throwsFormatException,
    );
    expect(
      () => CloudWalletBalance.fromCallableData({'hearts': 2, 'gems': -1}),
      throwsFormatException,
    );
    expect(
      () => CloudWalletBalance.fromCallableData({'hearts': 2.5, 'gems': 1}),
      throwsFormatException,
    );
  });
}
