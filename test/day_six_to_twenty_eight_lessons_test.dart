import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:english_master_ai/screens/day_one_lesson_screen.dart';
import 'package:english_master_ai/services/learning_progress_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Day 6 has a distinct vocabulary lesson', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await LearningProgressStore.open(userKey: 'day-six-user');
    for (var day = 1; day <= 5; day++) {
      for (final activity in LearningProgressStore.dailyActivities) {
        await store.markActivityComplete(day, activity);
      }
      await store.saveDailyTestScore(day, 70);
    }

    await tester.pumpWidget(const MaterialApp(
      home: DayOneLessonScreen(userKey: 'day-six-user', activityId: 'vocabulary', day: 6),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Clothes and colours'), findsOneWidget);
    expect(find.text('shirt'), findsOneWidget);
    expect(find.text('پیراهن'), findsOneWidget);
  });

  test('days 6 through 28 generate six test questions from their lessons', () {
    for (var day = 6; day <= 28; day++) {
      final questions = DayOneLessonScreen.dailyQuestionsForDay(day);
      expect(questions, hasLength(6), reason: 'Day $day must test all six skills');
      expect(questions.map((q) => q.category).toSet(), containsAll([
        'Grammar', 'Vocabulary', 'Listening', 'Reading', 'Speaking', 'Writing',
      ]));
      expect(questions.fold<int>(0, (sum, q) => sum + q.points), 100);
    }
  });

  testWidgets('Day 28 has review lessons for all six daily activities', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await LearningProgressStore.open(userKey: 'day-28-user');
    for (var day = 1; day <= 27; day++) {
      for (final activity in LearningProgressStore.dailyActivities) {
        await store.markActivityComplete(day, activity);
      }
      await store.saveDailyTestScore(day, 70);
    }

    for (final activity in LearningProgressStore.dailyActivities) {
      await tester.pumpWidget(MaterialApp(
        home: DayOneLessonScreen(userKey: 'day-28-user', activityId: activity, day: 28),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Day 28 • Beginner'), findsOneWidget);
      expect(find.text('This lesson is not available yet.'), findsNothing);
    }
  });
}
