import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:english_master_ai/screens/learning_start_screen.dart';
import 'package:english_master_ai/screens/placement_assessment_screen.dart';

void main() {
  testWidgets('placement choice opens the interactive assessment',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: LearningStartScreen()),
    );

    expect(find.text('Start from zero'), findsOneWidget);
    expect(find.text('Take a placement test'), findsOneWidget);

    await tester.tap(find.text('Take a placement test'));
    await tester.pumpAndSettle();

    expect(find.byType(PlacementAssessmentScreen), findsOneWidget);
    expect(find.text('Question 1 of 12'), findsOneWidget);
  });

  testWidgets('starting from zero invokes the supplied callback',
      (tester) async {
    var started = false;
    await tester.pumpWidget(
      MaterialApp(
        home: LearningStartScreen(
          onStartFromZero: () => started = true,
        ),
      ),
    );

    await tester.tap(find.text('Start from zero'));
    await tester.pump();

    expect(started, isTrue);
  });
}
