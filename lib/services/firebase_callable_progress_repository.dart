import 'package:cloud_functions/cloud_functions.dart';

import '../models/learning_rules.dart';
import 'learning_progress_store.dart';

/// Callable Functions adapter for reading cloud progress and recording
/// activity completion. Daily test grading is performed by the dedicated
/// assessment callables from DailyTestScreen; this repository does not accept
/// client-supplied scores. It must be explicitly injected into the dashboard.
class FirebaseCallableProgressRepository
    implements LearningProgressRepository {
  FirebaseCallableProgressRepository._(this._functions, this._days, this._finalExamScore, this._finalExamPassed, this._mistakesBySkill, this._recentMistakes);

  final FirebaseFunctions _functions;
  final Map<int, Map<String, dynamic>> _days;
  final int? _finalExamScore;
  final bool _finalExamPassed;
  final Map<LearningSkill, int> _mistakesBySkill;
  final List<LearningMistake> _recentMistakes;

  static const _activityIds = <String>{
    'vocabulary',
    'grammar',
    'listening',
    'writing',
    'reading',
    'speaking',
  };

  static Future<FirebaseCallableProgressRepository> open({
    FirebaseFunctions? functions,
  }) async {
    final client = functions ?? FirebaseFunctions.instance;
    final response = await client.httpsCallable('getMyProgress').call();
    final payload = response.data;
    if (payload is! Map) {
      throw const FormatException('Invalid progress response.');
    }
    final rawDays = payload['days'];
    final days = <int, Map<String, dynamic>>{};
    if (rawDays is Map) {
      for (final entry in rawDays.entries) {
        final id = entry.key.toString();
        final match = RegExp(r'^day-(\d{1,2})$').firstMatch(id);
        final day = int.tryParse(match?.group(1) ?? id);
        if (day == null || day < 1 || day > 28 || entry.value is! Map) {
          continue;
        }
        days[day] = Map<String, dynamic>.from(entry.value as Map);
      }
    }
    final rawStats = payload['mistakesBySkill'];
    final mistakesBySkill = <LearningSkill, int>{};
    for (final skill in LearningSkill.values) {
      final value = rawStats is Map ? rawStats[skill.name] : null;
      mistakesBySkill[skill] = value is int && value >= 0 ? value : 0;
    }
    final rawMistakes = payload['mistakes'];
    final recentMistakes = rawMistakes is List
        ? rawMistakes.map(LearningMistake.fromJson).whereType<LearningMistake>().toList(growable: false)
        : <LearningMistake>[];
    final rawExam = payload['finalExam'];
    final score = rawExam is Map && rawExam['score'] is int ? rawExam['score'] as int : null;
    final passed = rawExam is Map && rawExam['passed'] == true;
    return FirebaseCallableProgressRepository._(client, days, score, passed, mistakesBySkill, recentMistakes);
  }

  @override
  int? get finalExamScore => _finalExamScore;

  @override
  bool get finalExamPassed => _finalExamPassed;

  @override
  int get completedDays =>
      List<int>.generate(28, (index) => index + 1)
          .where((day) => _days[day]?['passed'] == true)
          .length;

  @override
  Set<String> completedActivities(int day) {
    _validateDay(day);
    final value = _days[day]?['completedActivities'];
    return value is List
        ? value.whereType<String>().toSet()
        : <String>{};
  }

  @override
  double dailyCompletion(int day) =>
      completedActivities(day).length / _activityIds.length;

  @override
  int mistakesFor(LearningSkill skill) => _mistakesBySkill[skill] ?? 0;

  @override
  List<LearningMistake> get recentMistakes => List<LearningMistake>.unmodifiable(_recentMistakes);

  @override
  Future<void> recordWrongAnswer({required LearningSkill skill, required int day, required String activityId, required String prompt, required String selectedAnswer, required String correctAnswer}) async {
    _validateDay(day);
    if (!_activityIds.contains(activityId) || activityId != skill.name) {
      throw ArgumentError.value(activityId, 'activityId', 'Activity must match the learning skill.');
    }
    await _functions.httpsCallable('recordMyMistake').call({
      'skill': skill.name,
      'day': day,
      'activityId': activityId,
      'prompt': prompt,
      'selectedAnswer': selectedAnswer,
      'correctAnswer': correctAnswer,
    });
    _mistakesBySkill[skill] = (_mistakesBySkill[skill] ?? 0) + 1;
    _recentMistakes.insert(0, LearningMistake(
      skill: skill.name,
      day: day,
      activityId: activityId,
      prompt: prompt,
      selectedAnswer: selectedAnswer,
      correctAnswer: correctAnswer,
      recordedAt: DateTime.now().toUtc().toIso8601String(),
    ));
    if (_recentMistakes.length > 50) _recentMistakes.removeLast();
  }

  @override
  bool isDayUnlocked(int day) {
    if (day < 1 || day > 28) return false;
    return day == 1 || _days[day - 1]?['passed'] == true;
  }

  @override
  Future<void> recordMistake(LearningSkill skill) async {
    throw StateError('Mistake tracking is not available in the cloud backend yet.');
  }

  @override
  Future<void> markActivityComplete(int day, String activityId) async {
    _validateDay(day);
    if (!_activityIds.contains(activityId)) {
      throw ArgumentError.value(activityId, 'activityId', 'Unknown activity.');
    }
    if (!isDayUnlocked(day)) {
      throw StateError('This learning day is still locked.');
    }
    await _functions.httpsCallable('markMyActivityComplete').call({
      'day': day,
      'activityId': activityId,
    });
    final completed = completedActivities(day)..add(activityId);
    _days[day] = {
      ...?_days[day],
      'completedActivities': completed.toList()..sort(),
    };
  }

  @override
  Future<bool> saveDailyTestScore(int day, int score) async {
    throw StateError(
      'Cloud daily-test grading is not available; no score was saved.',
    );
  }

  @override
  Future<bool> saveFinalExamScore(int score) async {
    throw StateError(
      'Cloud final-exam grading is not available; no score was saved.',
    );
  }

  void _validateDay(int day) {
    if (day < 1 || day > 28) {
      throw RangeError.range(day, 1, 28, 'day');
    }
  }
}
