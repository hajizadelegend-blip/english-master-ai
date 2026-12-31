import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Device-local gamification profile. Rewards are for motivation only and are
/// not authoritative for leaderboards, prizes, subscriptions or account security.
class GamificationProfile {
  const GamificationProfile({
    required this.xp,
    required this.streakDays,
    required this.level,
    required this.completedActivities,
    required this.lastStudyDate,
    required this.hearts,
    required this.gems,
    required this.dailyActivities,
    required this.dailyQuestClaimed,
  });

  final int xp;
  final int streakDays;
  final int level;
  final int completedActivities;
  final String? lastStudyDate;
  final int hearts;
  final int gems;
  final int dailyActivities;
  final bool dailyQuestClaimed;

  int get xpIntoLevel => xp % 100;
  int get xpToNextLevel => 100 - xpIntoLevel;
}

class GamificationStore {
  GamificationStore._(this._preferences, this._userKey);

  final SharedPreferences _preferences;
  final String _userKey;
  String get _key => 'english_master_game_v1_$_userKey';

  static Future<GamificationStore> open({required String userKey}) async {
    if (userKey.trim().isEmpty) {
      throw ArgumentError.value(userKey, 'userKey', 'Must not be empty.');
    }
    return GamificationStore._(
      await SharedPreferences.getInstance(),
      userKey.trim(),
    );
  }

  Map<String, dynamic> _read() {
    final raw = _preferences.getString(_key);
    if (raw == null) return <String, dynamic>{};
    try {
      final value = jsonDecode(raw);
      return value is Map<String, dynamic> ? value : <String, dynamic>{};
    } on FormatException {
      return <String, dynamic>{};
    }
  }

  Future<void> _write(Map<String, dynamic> data) async {
    if (!await _preferences.setString(_key, jsonEncode(data))) {
      throw StateError('Could not save game progress.');
    }
  }

  GamificationProfile get profile => profileAt(DateTime.now());

  /// Builds a profile for a specific local date (useful for deterministic history/tests).
  GamificationProfile profileAt(DateTime now) {
    final data = _read();
    final xp = data['xp'] is int && data['xp'] >= 0 ? data['xp'] as int : 0;
    final ids = (data['activities'] as List?)?.whereType<String>().toSet() ?? <String>{};
    final streak = data['streak'] is int && data['streak'] >= 0 ? data['streak'] as int : 0;
    return GamificationProfile(
      xp: xp,
      streakDays: streak,
      level: xp ~/ 100 + 1,
      completedActivities: ids.length,
      lastStudyDate: data['lastStudyDate'] is String ? data['lastStudyDate'] as String : null,
      hearts: data['hearts'] is int ? (data['hearts'] as int).clamp(0, 5).toInt() : 5,
      gems: data['gems'] is int && data['gems'] >= 0 ? data['gems'] as int : 0,
      dailyActivities: data['dailyDate'] == _dateKey(now) && data['dailyActivities'] is int
          ? (data['dailyActivities'] as int).clamp(0, 100).toInt()
          : 0,
      dailyQuestClaimed: data['dailyQuestClaimedDate'] == _dateKey(now),
    );
  }

  /// Awards 10 XP once per unique day/activity pair.
  Future<bool> awardActivity({required int day, required String activityId, DateTime? now}) async {
    if (day < 1 || day > 28) throw RangeError.range(day, 1, 28, 'day');
    if (!const {'vocabulary', 'grammar', 'listening', 'writing', 'reading', 'speaking'}.contains(activityId)) {
      throw ArgumentError.value(activityId, 'activityId', 'Unknown activity.');
    }
    final data = _read();
    final activities = (data['activities'] as List?)?.whereType<String>().toSet() ?? <String>{};
    final id = '$day:$activityId';
    if (!activities.add(id)) return false;

    final today = _dateKey(now ?? DateTime.now());
    final last = data['lastStudyDate'] as String?;
    final yesterday = _dateKey((now ?? DateTime.now()).subtract(const Duration(days: 1)));
    var streak = data['streak'] is int ? data['streak'] as int : 0;
    if (last != today) {
      streak = last == yesterday ? streak + 1 : 1;
    }
    data['activities'] = activities.toList()..sort();
    final dailyDate = data['dailyDate'] as String?;
    final previousDailyCount = dailyDate == today && data['dailyActivities'] is int
        ? (data['dailyActivities'] as int)
        : 0;
    data['dailyDate'] = today;
    data['dailyActivities'] = previousDailyCount + 1;
    data['xp'] = (data['xp'] is int ? data['xp'] as int : 0) + 10;
    data['streak'] = streak;
    data['lastStudyDate'] = today;
    await _write(data);
    return true;
  }

  /// Claims the daily three-activity quest once per local calendar day.
  /// Returns false until the goal is reached or if already claimed today.
  Future<bool> claimDailyQuestReward({DateTime? now}) async {
    final today = _dateKey(now ?? DateTime.now());
    final data = _read();
    final count = data['dailyDate'] == today && data['dailyActivities'] is int
        ? (data['dailyActivities'] as int)
        : 0;
    if (count < 3 || data['dailyQuestClaimedDate'] == today) return false;
    data['dailyQuestClaimedDate'] = today;
    data['gems'] = (data['gems'] is int ? data['gems'] as int : 0) + 10;
    await _write(data);
    return true;
  }
  /// Awards a one-time 50 XP bonus for passing each day's test.
  Future<bool> awardDailyPass({required int day}) async {
    if (day < 1 || day > 28) throw RangeError.range(day, 1, 28, 'day');
    final data = _read();
    final passed = (data['passedDays'] as List?)?.whereType<int>().toSet() ?? <int>{};
    if (!passed.add(day)) return false;
    data['passedDays'] = passed.toList()..sort();
    data['xp'] = (data['xp'] is int ? data['xp'] as int : 0) + 50;
    data['gems'] = (data['gems'] is int ? data['gems'] as int : 0) + 5;
    await _write(data);
    return true;
  }


  /// Spend one heart after an unsuccessful exercise. Returns false at zero.
  Future<bool> spendHeart() async {
    final data = _read();
    final hearts = data['hearts'] is int ? (data['hearts'] as int).clamp(0, 5).toInt() : 5;
    if (hearts == 0) return false;
    data['hearts'] = hearts - 1;
    await _write(data);
    return true;
  }

  /// Restore hearts, never exceeding the five-heart maximum.
  Future<void> restoreHearts({int amount = 1}) async {
    if (amount < 1) throw RangeError.range(amount, 1, 5, 'amount');
    final data = _read();
    final hearts = data['hearts'] is int ? (data['hearts'] as int).clamp(0, 5) : 5;
    data['hearts'] = (hearts + amount).clamp(0, 5).toInt();
    await _write(data);
  }

  /// Add earned gems to the learner's local reward balance.
  Future<void> awardGems(int amount) async {
    if (amount < 1) throw RangeError.range(amount, 1, 100000, 'amount');
    final data = _read();
    final gems = data['gems'] is int && data['gems'] >= 0 ? data['gems'] as int : 0;
    data['gems'] = gems + amount;
    await _write(data);
  }


  /// Spend gems for an in-app reward. Returns false when the balance is too low.
  Future<bool> spendGems(int amount) async {
    if (amount < 1) throw RangeError.range(amount, 1, 100000, 'amount');
    final data = _read();
    final gems = data['gems'] is int && data['gems'] >= 0 ? data['gems'] as int : 0;
    if (gems < amount) return false;
    data['gems'] = gems - amount;
    await _write(data);
    return true;
  }

  String _dateKey(DateTime value) {
    final local = value.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
