import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/learning_rules.dart';


class LearningMistake {
  const LearningMistake({
    required this.skill, required this.day, required this.activityId,
    required this.prompt, required this.selectedAnswer,
    required this.correctAnswer, required this.recordedAt,
  });
  final String skill;
  final int day;
  final String activityId;
  final String prompt;
  final String selectedAnswer;
  final String correctAnswer;
  final String recordedAt;

  Map<String, dynamic> toJson() => {
    'skill': skill, 'day': day, 'activityId': activityId,
    'prompt': prompt, 'selectedAnswer': selectedAnswer,
    'correctAnswer': correctAnswer, 'recordedAt': recordedAt,
  };

  static LearningMistake? fromJson(dynamic value) {
    if (value is! Map) return null;
    final data = Map<String, dynamic>.from(value);
    final skill = data['skill'];
    final day = data['day'];
    const validSkills = LearningSkill.values.map((value) => value.name).toSet();
    final activityId = data['activityId'] is String ? data['activityId'] as String : skill;
    final prompt = data['prompt'];
    final selectedAnswer = data['selectedAnswer'];
    final correctAnswer = data['correctAnswer'];
    final recordedAt = data['recordedAt'];
    if (skill is! String || !validSkills.contains(skill) ||
        day is! int || day < 1 || day > 28 ||
        activityId != skill ||
        prompt is! String || prompt.trim().isEmpty ||
        selectedAnswer is! String || selectedAnswer.trim().isEmpty ||
        correctAnswer is! String || correctAnswer.trim().isEmpty ||
        recordedAt is! String || DateTime.tryParse(recordedAt) == null) {
      return null;
    }
    return LearningMistake(
      skill: skill,
      day: day,
      activityId: activityId,
      prompt: prompt,
      selectedAnswer: selectedAnswer,
      correctAnswer: correctAnswer,
      recordedAt: recordedAt,
    );
  }
}
/// Contract used by learning screens. A future cloud implementation can
/// implement this interface without changing dashboard or lesson UI code.
abstract interface class LearningProgressRepository {
  int? get finalExamScore;
  bool get finalExamPassed;
  int get completedDays;
  Set<String> completedActivities(int day);
  double dailyCompletion(int day);
  int mistakesFor(LearningSkill skill);
  List<LearningMistake> get recentMistakes;
  Future<void> recordWrongAnswer({required LearningSkill skill, required int day, required String activityId, required String prompt, required String selectedAnswer, required String correctAnswer});
  bool isDayUnlocked(int day);
  Future<void> recordMistake(LearningSkill skill);
  Future<void> markActivityComplete(int day, String activityId);
  Future<bool> saveDailyTestScore(int day, int score);
  Future<bool> saveFinalExamScore(int score);
}

/// Creates a progress repository for the authenticated provider UID.
typedef LearningProgressRepositoryFactory =
    Future<LearningProgressRepository> Function(String userKey);

/// Local progress cache for the learning UI.
///
/// This is a device-local foundation, not a cross-device account database.
/// Replace or synchronize it with an authenticated backend before production.
class LearningProgressStore implements LearningProgressRepository {
  LearningProgressStore._(this._preferences, this._userKey);

  final SharedPreferences _preferences;
  final String _userKey;

  static const dailyActivities = <String>[
    'vocabulary',
    'grammar',
    'listening',
    'writing',
    'reading',
    'speaking',
  ];

  String get _storageKey => 'english_master_progress_$_userKey';

  static Future<LearningProgressStore> open({
    required String userKey,
  }) async {
    if (userKey.trim().isEmpty) {
      throw ArgumentError.value(userKey, 'userKey', 'Must not be empty.');
    }
    final preferences = await SharedPreferences.getInstance();
    return LearningProgressStore._(preferences, userKey.trim());
  }

  Map<String, dynamic> _read() {
    final raw = _preferences.getString(_storageKey);
    if (raw == null || raw.isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? decoded
          : <String, dynamic>{};
    } on FormatException {
      return <String, dynamic>{};
    }
  }

  Future<void> _write(Map<String, dynamic> data) async {
    final saved = await _preferences.setString(_storageKey, jsonEncode(data));
    if (!saved) {
      throw StateError('Could not save learning progress on this device.');
    }
  }

  Map<String, dynamic> _day(Map<String, dynamic> data, int day) {
    if (day < 1 || day > 28) {
      throw RangeError.range(day, 1, 28, 'day');
    }
    final days = Map<String, dynamic>.from(
      (data['days'] as Map?)?.cast<String, dynamic>() ?? const {},
    );
    final current = Map<String, dynamic>.from(
      (days['$day'] as Map?)?.cast<String, dynamic>() ?? const {},
    );
    days['$day'] = current;
    data['days'] = days;
    return current;
  }

  Set<String> completedActivities(int day) {
    final data = _read();
    final current = _day(data, day);
    return Set<String>.from(
      (current['completed'] as List?)?.whereType<String>() ?? const <String>[],
    );
  }

  double dailyCompletion(int day) =>
      completedActivities(day).length / dailyActivities.length;

  int? get finalExamScore {
    final value = _read()['finalExamScore'];
    return value is int ? value : null;
  }

  bool get finalExamPassed => _read()['finalExamPassed'] == true;

  int get completedDays {
    final data = _read();
    final days = (data['days'] as Map?)?.cast<String, dynamic>() ?? const {};
    var count = 0;
    for (var day = 1; day <= 28; day++) {
      final current = (days['$day'] as Map?)?.cast<String, dynamic>() ?? const {};
      if (current['passed'] == true) count++;
    }
    return count;
  }

  @override
  List<LearningMistake> get recentMistakes {
    final raw = _read()['mistakeHistory'];
    if (raw is! List) return const <LearningMistake>[];
    return raw.map(LearningMistake.fromJson).whereType<LearningMistake>().toList().reversed.toList();
  }

  @override
  Future<void> recordWrongAnswer({required LearningSkill skill, required int day, required String activityId, required String prompt, required String selectedAnswer, required String correctAnswer}) async {
    if (day < 1 || day > 28) throw RangeError.range(day, 1, 28, 'day');
    if (prompt.trim().isEmpty || selectedAnswer.trim().isEmpty || correctAnswer.trim().isEmpty) throw ArgumentError('Mistake details must not be empty.');
    final data = _read();
    final history = (data['mistakeHistory'] as List?)?.whereType<Map>().map((entry) => Map<String, dynamic>.from(entry)).toList() ?? <Map<String, dynamic>>[];
    history.add(LearningMistake(skill: skill.name, day: day, activityId: activityId, prompt: prompt, selectedAnswer: selectedAnswer, correctAnswer: correctAnswer, recordedAt: DateTime.now().toIso8601String()).toJson());
    if (history.length > 100) history.removeRange(0, history.length - 100);
    data['mistakeHistory'] = history;
    final mistakes = Map<String, dynamic>.from((data['mistakes'] as Map?)?.cast<String, dynamic>() ?? const {});
    mistakes[skill.name] = (mistakes[skill.name] as int? ?? 0) + 1;
    data['mistakes'] = mistakes;
    await _write(data);
  }
  int mistakesFor(LearningSkill skill) {
    final data = _read();
    final mistakes =
        (data['mistakes'] as Map?)?.cast<String, dynamic>() ?? const {};
    final value = mistakes[skill.name];
    return value is int && value >= 0 ? value : 0;
  }

  Future<void> recordMistake(LearningSkill skill) async {
    final data = _read();
    final mistakes = Map<String, dynamic>.from(
      (data['mistakes'] as Map?)?.cast<String, dynamic>() ?? const {},
    );
    mistakes[skill.name] = (mistakes[skill.name] as int? ?? 0) + 1;
    data['mistakes'] = mistakes;
    await _write(data);
  }

  Future<void> markActivityComplete(int day, String activityId) async {
    if (!dailyActivities.contains(activityId)) {
      throw ArgumentError.value(activityId, 'activityId', 'Unknown activity.');
    }
    if (!isDayUnlocked(day)) {
      throw StateError('This learning day is still locked.');
    }
    final data = _read();
    final current = _day(data, day);
    final completed = Set<String>.from(
      (current['completed'] as List?)?.whereType<String>() ?? const <String>[],
    )..add(activityId);
    current['completed'] = completed.toList()..sort();
    await _write(data);
  }

  Future<bool> saveDailyTestScore(int day, int score) async {
    if (score < 0 || score > 100) {
      throw RangeError.range(score, 0, 100, 'score');
    }
    if (!isDayUnlocked(day)) {
      throw StateError('This learning day is still locked.');
    }
    if (completedActivities(day).length != dailyActivities.length) {
      throw StateError('Complete all daily activities before taking the test.');
    }
    final data = _read();
    final current = _day(data, day);
    final passed = DailyTestResult(score).passed;
    current['testScore'] = score;
    current['passed'] = passed;
    await _write(data);
    return passed;
  }

  /// Saves the level exam result only after all 28 daily tests have passed.
  Future<bool> saveFinalExamScore(int score) async {
    if (score < 0 || score > 100) {
      throw RangeError.range(score, 0, 100, 'score');
    }
    if (completedDays != 28) {
      throw StateError('Complete all 28 daily tests before taking the level exam.');
    }
    final data = _read();
    final passed = score >= LevelExamWeights.passMark;
    data['finalExamScore'] = score;
    data['finalExamPassed'] = passed;
    await _write(data);
    return passed;
  }

  /// A learner can work on a day only after the previous day has passed.
  bool isDayUnlocked(int day) {
    if (day < 1 || day > 28) return false;
    if (day == 1) return true;
    final data = _read();
    final days = (data['days'] as Map?)?.cast<String, dynamic>() ?? const {};
    final previous = (days['${day - 1}'] as Map?)
            ?.cast<String, dynamic>() ??
        const {};
    return previous['passed'] == true;
  }
}
