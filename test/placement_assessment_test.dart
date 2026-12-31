import 'package:flutter_test/flutter_test.dart';
import 'package:english_master_ai/screens/placement_assessment_screen.dart';

void main() {
  test('placement question bank has unique IDs and valid answer indexes', () {
    final ids = placementQuestions.map((q) => q.id).toSet();

    expect(ids.length, placementQuestions.length);
    for (final question in placementQuestions) {
      expect(question.options.length, greaterThanOrEqualTo(2));
      expect(question.correctIndex, inInclusiveRange(0, question.options.length - 1));
    }
  });

  test('placement result maps percentage to a preliminary level', () {
    expect(
      const PlacementResult(correct: 2, total: 12).estimatedLevel,
      'Beginner',
    );
    expect(
      const PlacementResult(correct: 5, total: 12).estimatedLevel,
      'Elementary',
    );
    expect(
      const PlacementResult(correct: 8, total: 12).estimatedLevel,
      'Intermediate',
    );
    expect(
      const PlacementResult(correct: 10, total: 12).estimatedLevel,
      'Upper-intermediate',
    );
  });

  test('placement percentage safely handles empty assessment', () {
    expect(const PlacementResult(correct: 0, total: 0).percentage, 0);
  });
}
