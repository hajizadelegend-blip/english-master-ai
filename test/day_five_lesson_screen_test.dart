import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:english_master_ai/screens/day_one_lesson_screen.dart';
import 'package:english_master_ai/services/learning_progress_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Day 5 food lesson saves completion after earlier days pass', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await LearningProgressStore.open(userKey: 'day-five-user');
    for (var day = 1; day <= 4; day++) {
      for (final activity in LearningProgressStore.dailyActivities) {
        await store.markActivityComplete(day, activity);
      }
      await store.saveDailyTestScore(day, 70);
    }

    await tester.pumpWidget(const MaterialApp(
      home: DayOneLessonScreen(userKey: 'day-five-user', activityId: 'vocabulary', day: 5),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Food and drinks'), findsOneWidget);
    await tester.ensureVisible(find.byType(RadioListTile<int>).at(1));
    await tester.pumpAndSettle();
    tester.widget<RadioListTile<int>>(find.byType(RadioListTile<int>).at(1)).onChanged!(1);
    await tester.pump();
    await tester.pump();
    await tester.scrollUntilVisible(find.text('Check answer and complete lesson'), 350);
    await tester.ensureVisible(find.text('Check answer and complete lesson'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer and complete lesson'));
    await tester.pumpAndSettle();

    expect(store.completedActivities(5), contains('vocabulary'));
  });
}
