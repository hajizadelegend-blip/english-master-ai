import 'package:cloud_functions/cloud_functions.dart';

class CloudGamificationState {
  const CloudGamificationState({required this.xp, required this.completedActivityCount, required this.dailyActivities, required this.dailyQuestClaimed, required this.streakDays, required this.lastStudyDate});
  final int xp;
  final int completedActivityCount;
  final int dailyActivities;
  final bool dailyQuestClaimed;
  final int streakDays;
  final String lastStudyDate;

  static CloudGamificationState fromCallableData(Object? value) {
    if (value is! Map) throw const FormatException('Gamification response must be an object.');
    int read(String key) {
      final v = value[key];
      if (v is! int || v < 0) throw FormatException('Invalid $key in gamification response.');
      return v;
    }
    final claimed = value['dailyQuestClaimed'];
    if (claimed is! bool) throw const FormatException('Invalid dailyQuestClaimed value.');
    final lastStudyDate = value['lastStudyDate'];
    if (lastStudyDate is! String) throw const FormatException('Invalid lastStudyDate value.');
    return CloudGamificationState(xp: read('xp'), completedActivityCount: read('completedActivityCount'), dailyActivities: read('dailyActivities'), dailyQuestClaimed: claimed, streakDays: read('streakDays'), lastStudyDate: lastStudyDate);
  }

  int get level => xp ~/ 100 + 1;
  int get xpIntoLevel => xp % 100;
}

class FirebaseGamificationRepository {
  FirebaseGamificationRepository(this._functions);
  final FirebaseFunctions _functions;
  factory FirebaseGamificationRepository.open() => FirebaseGamificationRepository(FirebaseFunctions.instance);

  Future<CloudGamificationState> getState() async {
    final result = await _functions.httpsCallable('getMyGamification').call();
    return CloudGamificationState.fromCallableData(result.data);
  }

  Future<bool> importLegacyProgress({
    required int xp,
    required int completedActivityCount,
    required int hearts,
    required int gems,
    required int streakDays,
    required String lastStudyDate,
  }) async {
    final result = await _functions.httpsCallable('importMyLegacyProgress').call({
      'xp': xp,
      'completedActivityCount': completedActivityCount,
      'hearts': hearts,
      'gems': gems,
      'streakDays': streakDays,
      'lastStudyDate': lastStudyDate,
    });
    final data = result.data;
    if (data is! Map || data['imported'] is! bool) {
      throw const FormatException('Invalid legacy import response.');
    }
    return data['imported'] as bool;
  }

  Future<bool> claimDailyQuest() async {
    final result = await _functions.httpsCallable('claimMyDailyQuest').call();
    final data = result.data;
    if (data is! Map || data['claimed'] is! bool) {
      throw const FormatException('Invalid daily quest response.');
    }
    return data['claimed'] as bool;
  }
}
