import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:english_master_ai/screens/day_one_lesson_screen.dart';
import 'package:english_master_ai/services/learning_progress_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Day 3 lesson displays and saves its own activity', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await LearningProgressStore.open(userKey: 'day-three-user');
    for (var day = 1; day <= 2; day++) {
      for (final activity in LearningProgressStore.dailyActivities) {
        await store.markActivityComplete(day, activity);
      }
      await store.saveDailyTestScore(day, 70);
    }

    await tester.pumpWidget(const MaterialApp(
      home: DayOneLessonScreen(userKey: 'day-three-user', activityId: 'grammar', day: 3),
    ));
    await tester.pumpAndSettle();

    expect(find.text('There is and there are'), findsOneWidget);
    expect(find.text('Choose the correct sentence.'), findsOneWidget);
    final correctChoice = find.byKey(const ValueKey('lesson-choice-2'));
    await tester.scrollUntilVisible(correctChoice, 250);
    await tester.ensureVisible(correctChoice);
    await tester.pumpAndSettle();
    await tester.tap(correctChoice);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Check answer and complete lesson'), 350);
    await tester.ensureVisible(find.text('Check answer and complete lesson'));
    await tester.pump();
    await tester.tap(find.text('Check answer and complete lesson'));
    await tester.pumpAndSettle();

    expect(store.completedActivities(3), contains('grammar'));
  });
}
