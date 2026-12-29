import 'package:cloud_functions/cloud_functions.dart';

import '../models/learning_rules.dart';
import 'learning_progress_store.dart';

/// Callable Functions adapter for reading a user's cloud progress and
/// recording authenticated activity completion.
///
/// This adapter intentionally does not save assessment scores: the callable
/// backend rejects score submissions until server-side grading is available.
/// It is not yet selected by the app's default dashboard factory.
class FirebaseCallableProgressRepository
    implements LearningProgressRepository {
  FirebaseCallableProgressRepository._(this._functions, this._days);

  final FirebaseFunctions _functions;
  final Map<int, Map<String, dynamic>> _days;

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
    return FirebaseCallableProgressRepository._(client, days);
  }

  @override
  int? get finalExamScore => null;

  @override
  bool get finalExamPassed => false;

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
  int mistakesFor(LearningSkill skill) => 0;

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
