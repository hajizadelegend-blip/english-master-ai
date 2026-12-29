import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:english_master_ai/screens/day_one_lesson_screen.dart';
import 'package:english_master_ai/screens/main_dashboard.dart';
import 'package:english_master_ai/services/learning_progress_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('correct Day 1 answer saves activity completion', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(
      home: DayOneLessonScreen(userKey: 'lesson-user', activityId: 'vocabulary'),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Everyday greetings'), findsOneWidget);
    await tester.ensureVisible(find.text('Thank you'), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thank you'));
    await tester.pump();
    await tester.ensureVisible(find.text('Check answer and complete lesson'), alignment: 0.5);
    await tester.pump();
    await tester.tap(find.text('Check answer and complete lesson'));
    await tester.pumpAndSettle();

    final store = await LearningProgressStore.open(userKey: 'lesson-user');
    expect(store.completedActivities(1), contains('vocabulary'));
  });

  testWidgets('incorrect answer does not save activity completion', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(
      home: DayOneLessonScreen(userKey: 'lesson-user', activityId: 'vocabulary'),
    ));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Please'), alignment: 0.5);
    await tester.tap(find.text('Please'));
    await tester.pump();
    await tester.ensureVisible(find.text('Check answer and complete lesson'), alignment: 0.5);
    await tester.tap(find.text('Check answer and complete lesson'));
    await tester.pump();

    final store = await LearningProgressStore.open(userKey: 'lesson-user');
    expect(store.completedActivities(1), isEmpty);
    expect(find.text('Not quite. Review the lesson and try again.'), findsOneWidget);
  });

  testWidgets('dashboard opens a lesson and refreshes its progress', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: MainDashboard(userKey: 'dashboard-lesson-user')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Vocabulary'),
      250,
      scrollable: find.descendant(
        of: find.byType(MainDashboard),
        matching: find.byType(Scrollable),
      ).first,
    );
    await tester.tap(find.text('Vocabulary').first);
    await tester.pumpAndSettle();
    expect(find.byType(DayOneLessonScreen), findsOneWidget);

    await tester.ensureVisible(find.text('Thank you').first, alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thank you').first);
    await tester.pump();
    await tester.ensureVisible(find.text('Check answer and complete lesson').first, alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer and complete lesson').first);
    await tester.pumpAndSettle();

    expect(find.text('17%'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
  });
}
