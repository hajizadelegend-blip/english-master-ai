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
    await tester.scrollUntilVisible(find.byKey(const ValueKey('lesson-choice-1')), 250);
    await tester.tap(find.byKey(const ValueKey('lesson-choice-1')));
    await tester.pumpAndSettle();
    await tester.pump();
    await tester.pump();
    await tester.ensureVisible(find.text('Check answer and complete lesson'));
    await tester.pump();
    await tester.tap(find.text('Check answer and complete lesson'));
    await tester.pumpAndSettle();

    final store = await LearningProgressStore.open(userKey: 'lesson-user');
    expect(store.completedActivities(1), contains('vocabulary'));
  });

  testWidgets('writing lesson accepts a complete learner-written sentence', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(
      home: DayOneLessonScreen(userKey: 'writing-user', activityId: 'writing'),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Your turn to write'), findsOneWidget);
    final writingField = find.byKey(const ValueKey('writing-answer'));
    await tester.ensureVisible(writingField);
    await tester.pumpAndSettle();
    await tester.enterText(writingField, 'I am learning English.');
    await tester.ensureVisible(find.text('Check answer and complete lesson'));
    final action = tester.widget<FilledButton>(find.ancestor(of: find.text('Check answer and complete lesson'), matching: find.byType(FilledButton)));
    expect(action.onPressed, isNotNull);
    await tester.tap(find.text('Check answer and complete lesson'));
    await tester.pumpAndSettle();

    final store = await LearningProgressStore.open(userKey: 'writing-user');
    expect(store.completedActivities(1), contains('writing'));
  });

  testWidgets('incorrect answer does not save activity completion', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(
      home: DayOneLessonScreen(userKey: 'lesson-user', activityId: 'vocabulary'),
    ));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.byKey(const ValueKey('lesson-choice-0')), 250);
    await tester.tap(find.byKey(const ValueKey('lesson-choice-0')));
    await tester.pump();
    await tester.pump();
    await tester.ensureVisible(find.text('Check answer and complete lesson'));
    await tester.tap(find.text('Check answer and complete lesson'));
    await tester.pump();

    final store = await LearningProgressStore.open(userKey: 'lesson-user');
    expect(store.completedActivities(1), isEmpty);
    expect(find.text('Not quite. Your answer was saved to Mistake review. Try again.'), findsOneWidget);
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
    await tester.ensureVisible(find.text('Vocabulary').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vocabulary').first);
    await tester.pumpAndSettle();
    expect(find.byType(DayOneLessonScreen), findsOneWidget);

    await tester.scrollUntilVisible(find.byKey(const ValueKey('lesson-choice-1')), 250);
    await tester.tap(find.byKey(const ValueKey('lesson-choice-1')));
    await tester.pumpAndSettle();
    await tester.pump();
    await tester.pump();
    await tester.ensureVisible(find.text('Check answer and complete lesson').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer and complete lesson').first);
    await tester.pumpAndSettle();

    // Verify each boundary independently before checking the rendered percentage.
    expect(find.byType(DayOneLessonScreen), findsNothing);
    final savedProgress = await LearningProgressStore.open(userKey: 'dashboard-lesson-user');
    expect(savedProgress.completedActivities(1), contains('vocabulary'));

    // The dashboard reloads progress asynchronously after the lesson route
    // returns. Allow the SharedPreferences-backed load to finish before
    // asserting the refreshed percentage.
    for (var attempt = 0; attempt < 10 && find.text('17%').evaluate().isEmpty; attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();

    // The dashboard ListView retains its scroll offset after returning from
    // the lesson. Scroll back to the progress card before asserting its text.
    await tester.scrollUntilVisible(
      find.text('17%'),
      -250,
      scrollable: find.descendant(
        of: find.byType(MainDashboard),
        matching: find.byType(Scrollable),
      ).first,
    );

    expect(find.text('17%'), findsOneWidget);

    // The activity status is farther down the same scrollable dashboard.
    await tester.scrollUntilVisible(
      find.text('Completed'),
      250,
      scrollable: find.descendant(
        of: find.byType(MainDashboard),
        matching: find.byType(Scrollable),
      ).first,
    );
    expect(find.text('Completed'), findsOneWidget);
  });
}
