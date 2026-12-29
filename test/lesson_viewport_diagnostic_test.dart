import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:english_master_ai/screens/day_one_lesson_screen.dart';

void main() {
  testWidgets('lesson content receives a visible viewport', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: DayOneLessonScreen(userKey: 'viewport-user', activityId: 'vocabulary'),
    ));
    await tester.pumpAndSettle();

    final list = find.byType(ListView);
    expect(list, findsOneWidget);
    final viewport = tester.renderObject<RenderBox>(list);
    expect(viewport.size.height, greaterThan(0));
    expect(find.text('Everyday greetings'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Quick check'), 250);
    expect(find.text('Quick check'), findsOneWidget);
    expect(find.text('Check answer and complete lesson'), findsOneWidget);
  });
}
