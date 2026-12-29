import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:english_master_ai/screens/level_final_exam_screen.dart';
import 'package:english_master_ai/services/learning_progress_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('level exam stays locked until all 28 daily tests pass', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: LevelFinalExamScreen(userKey: 'exam-locked-user'),
    ));
    await tester.pumpAndSettle();

    expect(
      find.text('Complete and pass all 28 daily tests before taking the level exam.'),
      findsOneWidget,
    );
    expect(find.text('Submit level exam'), findsNothing);
  });

  testWidgets('level exam opens after all 28 daily tests pass', (tester) async {
    final store = await LearningProgressStore.open(userKey: 'exam-ready-user');
    for (var day = 1; day <= 28; day++) {
      for (final activity in LearningProgressStore.dailyActivities) {
        await store.markActivityComplete(day, activity);
      }
      await store.saveDailyTestScore(day, 70);
    }

    await tester.pumpWidget(const MaterialApp(
      home: LevelFinalExamScreen(userKey: 'exam-ready-user'),
    ));
    await tester.pumpAndSettle();

    expect(find.text('28-day level exam'), findsOneWidget);
    expect(find.textContaining('across the 28-day course'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Grammar • 15 points'), 250);
    expect(find.text('Grammar • 15 points'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Vocabulary • 15 points'), 250);
    expect(find.text('Vocabulary • 15 points'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Listening • 15 points'), 250);
    expect(find.text('Listening • 15 points'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Reading • 15 points'), 250);
    expect(find.text('Reading • 15 points'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Speaking • 20 points'), 250);
    expect(find.text('Speaking • 20 points'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Writing • 20 points'), 300);
    expect(find.text('Writing • 20 points'), findsOneWidget);
    expect(find.textContaining('across the 28-day course'), findsOneWidget);
    expect(find.text('Submit level exam'), findsOneWidget);
    expect(find.textContaining('seven lines'), findsOneWidget);
  });
}
