import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:english_master_ai/screens/day_one_lesson_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('diagnostic: inspect Day 1 lesson widget tree', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(
      home: DayOneLessonScreen(
        userKey: 'diagnostic-user',
        activityId: 'vocabulary',
      ),
    ));
    await tester.pumpAndSettle();

    final texts = find.byType(Text).evaluate().map((element) {
      final widget = element.widget as Text;
      return widget.data ?? widget.textSpan?.toPlainText() ?? '';
    }).toList();
    debugPrint('LESSON_DIAG screen=${find.byType(DayOneLessonScreen).evaluate().length} '
        'scaffold=${find.byType(Scaffold).evaluate().length} '
        'listView=${find.byType(ListView).evaluate().length} '
        'titleCount=${find.text('Everyday greetings').evaluate().length} '
        'texts=$texts');
    debugDumpApp();
    debugPrint('LESSON_DIAG_EXCEPTION=${tester.takeException()}');
  });
}
