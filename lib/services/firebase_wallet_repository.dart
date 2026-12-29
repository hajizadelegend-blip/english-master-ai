import 'package:cloud_functions/cloud_functions.dart';

class CloudWalletBalance {
  const CloudWalletBalance({required this.hearts, required this.gems});

  final int hearts;
  final int gems;

  static CloudWalletBalance fromCallableData(Object? value) {
    if (value is! Map) {
      throw const FormatException('Wallet response must be an object.');
    }
    final hearts = value['hearts'];
    final gems = value['gems'];
    if (hearts is! int || hearts < 0 || hearts > 5 ||
        gems is! int || gems < 0) {
      throw const FormatException('Wallet response contains invalid balances.');
    }
    return CloudWalletBalance(hearts: hearts, gems: gems);
  }
}

/// Thin client for server-owned wallet callables. It never writes Firestore
/// directly and does not accept client-selected prices or replacement balances.
class FirebaseWalletRepository {
  FirebaseWalletRepository(this._functions);

  final FirebaseFunctions _functions;

  factory FirebaseWalletRepository.open() =>
      FirebaseWalletRepository(FirebaseFunctions.instance);

  Future<CloudWalletBalance> getBalance() async {
    final result = await _functions.httpsCallable('getMyWallet').call();
    return CloudWalletBalance.fromCallableData(result.data);
  }

  Future<CloudWalletBalance> spendHeart() async {
    final result = await _functions.httpsCallable('spendMyHeart').call();
    final data = result.data;
    if (data is! Map || data['hearts'] is! int ||
        (data['hearts'] as int) < 0 || (data['hearts'] as int) > 5) {
      throw const FormatException('Heart spending returned an invalid balance.');
    }
    final current = await getBalance();
    return CloudWalletBalance(hearts: data['hearts'] as int, gems: current.gems);
  }

  Future<CloudWalletBalance> buyHeart() async {
    final result = await _functions.httpsCallable('buyMyHeart').call();
    return CloudWalletBalance.fromCallableData(result.data);
  }
}
