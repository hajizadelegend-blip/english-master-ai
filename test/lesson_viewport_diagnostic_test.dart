import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:english_master_ai/screens/day_one_lesson_screen.dart';

void main() {
  testWidgets('diagnose lesson viewport constraints', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: DayOneLessonScreen(userKey: 'diag-user', activityId: 'vocabulary'),
    ));
    await tester.pumpAndSettle();
    final list = find.byType(ListView);
    debugPrint('LESSON_VIEWPORT count=${list.evaluate().length}');
    if (list.evaluate().isNotEmpty) {
      final box = tester.renderObject<RenderBox>(list);
      debugPrint('LESSON_VIEWPORT size=${box.size} constraints=${box.constraints}');
    }
    debugPrint('LESSON_VIEWPORT titleCount=${find.text('Everyday greetings').evaluate().length}');
    debugPrint('LESSON_VIEWPORT unavailableCount=${find.text('This lesson is not available yet.').evaluate().length}');
    debugPrint('LESSON_VIEWPORT tree=${find.byType(DayOneLessonScreen).evaluate().first.toStringDeep()}');
    expect(list, findsOneWidget);
  });
}
