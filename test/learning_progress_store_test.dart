import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:english_master_ai/models/learning_rules.dart';
import 'package:english_master_ai/services/learning_progress_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('saves completed activities and calculates daily percentage', () async {
    final store = await LearningProgressStore.open(userKey: 'learner-1');

    await store.markActivityComplete(1, 'vocabulary');
    await store.markActivityComplete(1, 'grammar');

    expect(store.completedActivities(1), {'vocabulary', 'grammar'});
    expect(store.dailyCompletion(1), closeTo(2 / 6, 0.0001));
  });

  test('daily test score controls access to the next day', () async {
    final store = await LearningProgressStore.open(userKey: 'learner-1');

    expect(store.isDayUnlocked(1), isTrue);
    expect(store.isDayUnlocked(2), isFalse);

    await expectLater(
      store.saveDailyTestScore(1, 70),
      throwsStateError,
    );
    for (final activity in LearningProgressStore.dailyActivities) {
      await store.markActivityComplete(1, activity);
    }

    expect(await store.saveDailyTestScore(1, 69), isFalse);
    expect(store.isDayUnlocked(2), isFalse);

    expect(await store.saveDailyTestScore(1, 70), isTrue);
    expect(store.isDayUnlocked(2), isTrue);
    expect(store.completedDays, 1);
  });

  test('cannot record activities or tests for a locked day', () async {
    final store = await LearningProgressStore.open(userKey: 'learner-1');

    await expectLater(
      store.markActivityComplete(2, 'vocabulary'),
      throwsStateError,
    );
    await expectLater(
      store.saveDailyTestScore(2, 70),
      throwsStateError,
    );
  });

  test('stores mistake counts separately for each skill', () async {
    final store = await LearningProgressStore.open(userKey: 'learner-1');

    await store.recordMistake(LearningSkill.grammar);
    await store.recordMistake(LearningSkill.grammar);
    await store.recordMistake(LearningSkill.speaking);

    expect(store.mistakesFor(LearningSkill.grammar), 2);
    expect(store.mistakesFor(LearningSkill.speaking), 1);
    expect(store.mistakesFor(LearningSkill.reading), 0);
  });

  test('rejects an empty user key', () async {
    await expectLater(
      LearningProgressStore.open(userKey: ' '),
      throwsArgumentError,
    );
  });
  test('final exam is locked until all 28 daily tests pass', () async {
    final store = await LearningProgressStore.open(userKey: 'level-exam-user');

    await expectLater(store.saveFinalExamScore(80), throwsStateError);

    for (var day = 1; day <= 28; day++) {
      for (final activity in LearningProgressStore.dailyActivities) {
        await store.markActivityComplete(day, activity);
      }
      expect(await store.saveDailyTestScore(day, 70), isTrue);
    }

    expect(store.completedDays, 28);
    expect(await store.saveFinalExamScore(59), isFalse);
    expect(store.finalExamScore, 59);
    expect(store.finalExamPassed, isFalse);

    expect(await store.saveFinalExamScore(60), isTrue);
    expect(store.finalExamScore, 60);
    expect(store.finalExamPassed, isTrue);
  });

  test('stores exact incorrect answer details for mistake review', () async {
    final store = await LearningProgressStore.open(userKey: 'mistake-history-user');
    await store.recordWrongAnswer(
      skill: LearningSkill.grammar,
      day: 1,
      activityId: 'grammar',
      prompt: 'Choose the correct sentence.',
      selectedAnswer: 'She are happy.',
      correctAnswer: 'She is happy.',
    );
    expect(store.mistakesFor(LearningSkill.grammar), 1);
    expect(store.recentMistakes, hasLength(1));
    expect(store.recentMistakes.first.prompt, 'Choose the correct sentence.');
    expect(store.recentMistakes.first.selectedAnswer, 'She are happy.');
    expect(store.recentMistakes.first.correctAnswer, 'She is happy.');
    expect(store.recentMistakes.first.activityId, 'grammar');
  });
  test('LearningMistake round-trips through JSON and rejects invalid records', () {
    final mistake = LearningMistake(
      skill: 'grammar',
      day: 3,
      activityId: 'grammar',
      prompt: 'Choose the correct verb.',
      selectedAnswer: 'She go',
      correctAnswer: 'She goes',
      recordedAt: '2026-12-29T10:00:00.000Z',
    );
    expect(LearningMistake.fromJson(mistake.toJson())?.toJson(), mistake.toJson());
    expect(LearningMistake.fromJson({'skill': 'grammar', 'day': 99}), isNull);
    final valid = mistake.toJson();
    expect(LearningMistake.fromJson({...valid, 'skill': 'admin'}), isNull);
    expect(LearningMistake.fromJson({...valid, 'activityId': 'reading'}), isNull);
    expect(LearningMistake.fromJson({...valid, 'prompt': '  '}), isNull);
    expect(LearningMistake.fromJson({...valid, 'recordedAt': 'not-a-date'}), isNull);
  });

  test('keeps the newest 100 mistake records and exposes newest first', () async {
    final store = await LearningProgressStore.open(userKey: 'mistake-cap-user');
    for (var index = 0; index < 105; index++) {
      await store.recordWrongAnswer(
        skill: LearningSkill.grammar,
        day: 1,
        activityId: 'grammar',
        prompt: 'Question $index',
        selectedAnswer: 'Wrong $index',
        correctAnswer: 'Right $index',
      );
    }
    expect(store.recentMistakes, hasLength(100));
    expect(store.recentMistakes.first.prompt, 'Question 104');
    expect(store.recentMistakes.last.prompt, 'Question 5');
    expect(store.mistakesFor(LearningSkill.grammar), 105);
  });

}
