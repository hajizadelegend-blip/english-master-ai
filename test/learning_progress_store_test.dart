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
}
