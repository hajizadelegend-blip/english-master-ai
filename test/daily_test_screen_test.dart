import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:english_master_ai/screens/daily_test_screen.dart';
import 'package:english_master_ai/services/learning_progress_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('daily test stays locked until all six activities are complete', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: DailyTestScreen(userKey: 'learner-1', day: 1),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Complete all six daily lessons before taking this test.'), findsOneWidget);
    expect(find.text('Submit daily test'), findsNothing);
  });

  testWidgets('daily test opens after all six activities are completed', (tester) async {
    final store = await LearningProgressStore.open(userKey: 'learner-1');
    for (final activity in LearningProgressStore.dailyActivities) {
      await store.markActivityComplete(1, activity);
    }

    await tester.pumpWidget(const MaterialApp(
      home: DailyTestScreen(userKey: 'learner-1', day: 1),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Day 1 test'), findsOneWidget);
    expect(find.textContaining('70/100'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Submit daily test'), 400);
    expect(find.text('Submit daily test'), findsOneWidget);
  });
  testWidgets('failed daily test identifies the skills to review before retry', (tester) async {
    final store = await LearningProgressStore.open(userKey: 'retry-user');
    for (final activity in LearningProgressStore.dailyActivities) {
      await store.markActivityComplete(1, activity);
    }

    await tester.pumpWidget(const MaterialApp(
      home: DailyTestScreen(userKey: 'retry-user', day: 1),
    ));
    await tester.pumpAndSettle();

    const firstChoices = <String>[
      'She are happy.',
      'Gratitude',
      'Kabul',
      'A teacher',
      'Good morning!',
      'My name are Ali.',
    ];
    for (final choice in firstChoices) {
      await tester.scrollUntilVisible(find.text(choice), 320);
      await tester.tap(find.text(choice));
      await tester.pump();
    }

    await tester.scrollUntilVisible(find.text('Submit daily test'), 400);
    await tester.tap(find.text('Submit daily test'));
    await tester.pumpAndSettle();

    expect(find.text('Keep practising'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('Review and retry: focus on'),
      300,
    );
    expect(find.textContaining('Review and retry: focus on'), findsOneWidget);
    expect(find.textContaining('Grammar, Listening, Reading, Writing'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('Practice again:'), 300);
    expect(find.textContaining('Practice again:'), findsWidgets);
  });

}
