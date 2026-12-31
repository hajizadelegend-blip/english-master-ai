import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:english_master_ai/screens/day_one_lesson_screen.dart';
import 'package:english_master_ai/screens/main_dashboard.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('learning tab shows a 28-unit path and locks future units',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(home: MainDashboard(userKey: 'course-path-user')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Learning').first);
    await tester.pumpAndSettle();

    expect(find.text('UNIT 1 · First words'), findsOneWidget);
    await tester.ensureVisible(find.textContaining('UNIT 2').first);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('UNIT 2').first);
    await tester.pumpAndSettle();

    expect(find.text('Unit 2 locked'), findsOneWidget);
    expect(find.text('Complete the previous unit to unlock'), findsWidgets);
  });

  testWidgets('the current unit opens its first lesson', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(home: MainDashboard(userKey: 'course-path-open-user')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Learning').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('UNIT 1 · First words'));
    await tester.pumpAndSettle();

    expect(find.byType(DayOneLessonScreen), findsOneWidget);
  });
}
