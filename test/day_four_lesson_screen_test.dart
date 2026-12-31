import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:english_master_ai/screens/day_one_lesson_screen.dart';
import 'package:english_master_ai/services/learning_progress_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Day 4 grammar lesson saves completion after the earlier days pass', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await LearningProgressStore.open(userKey: 'day-four-user');
    for (var day = 1; day <= 3; day++) {
      for (final activity in LearningProgressStore.dailyActivities) {
        await store.markActivityComplete(day, activity);
      }
      await store.saveDailyTestScore(day, 70);
    }

    await tester.pumpWidget(const MaterialApp(
      home: DayOneLessonScreen(userKey: 'day-four-user', activityId: 'grammar', day: 4),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Present simple'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('He studies every day.'), 250);
    await tester.pumpAndSettle();
    await tester.tap(find.text('He studies every day.'));
    await tester.pumpAndSettle();
    await tester.pump();
    await tester.pump();
    await tester.scrollUntilVisible(find.text('Check answer and complete lesson'), 350);
    await tester.ensureVisible(find.text('Check answer and complete lesson'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer and complete lesson'));
    await tester.pumpAndSettle();

    expect(store.completedActivities(4), contains('grammar'));
  });
}
