import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:english_master_ai/screens/day_one_lesson_screen.dart';
import 'package:english_master_ai/services/learning_progress_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Day 2 lesson displays its own content and saves completion', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await LearningProgressStore.open(userKey: 'day-two-user');
    for (final activity in LearningProgressStore.dailyActivities) {
      await store.markActivityComplete(1, activity);
    }
    await store.saveDailyTestScore(1, 70);

    await tester.pumpWidget(const MaterialApp(
      home: DayOneLessonScreen(userKey: 'day-two-user', activityId: 'vocabulary', day: 2),
    ));
    await tester.pumpAndSettle();

    expect(find.text('People and family'), findsOneWidget);
    expect(find.text('What does “sister” mean?'), findsOneWidget);
    await tester.ensureVisible(find.byType(RadioListTile<int>).at(1));
    await tester.pumpAndSettle();
    tester.widget<RadioListTile<int>>(find.byType(RadioListTile<int>).at(1)).onChanged!(1);
    await tester.pump();
    await tester.pump();
    await tester.ensureVisible(find.text('Check answer and complete lesson'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer and complete lesson'));
    await tester.pumpAndSettle();

    expect(store.completedActivities(2), contains('vocabulary'));
  });

  testWidgets('Day 2 content is not shown as a Day 1 lesson', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(
      home: DayOneLessonScreen(userKey: 'day-one-user', activityId: 'vocabulary'),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Everyday greetings'), findsOneWidget);
    expect(find.text('People and family'), findsNothing);
  });
}
