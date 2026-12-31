import 'package:flutter_test/flutter_test.dart';
import 'package:english_master_ai/models/learning_rules.dart';

void main() {
  group('Daily test rules', () {
    test('70 passes and unlocks the next day', () {
      const result = DailyTestResult(70);
      expect(result.passed, isTrue);
      expect(result.unlocksNextDay, isTrue);
    });

    test('69 does not unlock the next day', () {
      const result = DailyTestResult(69);
      expect(result.passed, isFalse);
      expect(result.unlocksNextDay, isFalse);
    });
  });

  group('Final exam rules', () {
    test('uses the agreed six skill weights totaling 100', () {
      expect(LevelExamWeights.values.values.reduce((a, b) => a + b), 100);
    });

    test('accepts only scores within each category weight', () {
      final scores = {
        LearningSkill.grammar: 12,
        LearningSkill.vocabulary: 13,
        LearningSkill.listening: 10,
        LearningSkill.reading: 14,
        LearningSkill.speaking: 18,
        LearningSkill.writing: 17,
      };
      expect(LevelExamWeights.isValid(scores), isTrue);
      expect(LevelExamWeights.totalScore(scores), 84);
      expect(LevelExamWeights.passes(scores), isTrue);
    });

    test('rejects missing or over-weight category scores', () {
      expect(
        LevelExamWeights.isValid({LearningSkill.grammar: 15}),
        isFalse,
      );
      expect(
        LevelExamWeights.isValid({
          LearningSkill.grammar: 16,
          LearningSkill.vocabulary: 15,
          LearningSkill.listening: 15,
          LearningSkill.reading: 15,
          LearningSkill.speaking: 20,
          LearningSkill.writing: 20,
        }),
        isFalse,
      );
    });

    test('final exam content must be both taught and studied', () {
      const eligibility = ExamEligibility(
        taughtContentIds: {'grammar-01', 'vocab-01', 'reading-01'},
        studiedContentIds: {'grammar-01', 'reading-01'},
      );
      expect(eligibility.canAppearInFinalExam('grammar-01'), isTrue);
      expect(eligibility.canAppearInFinalExam('vocab-01'), isFalse);
      expect(eligibility.canAppearInFinalExam('outside-course'), isFalse);
      expect(eligibility.eligibleContentIds, {'grammar-01', 'reading-01'});
    });

    test('under 60 repeats the level; 60 advances after 28 days', () {
      const failed = LevelCycleResult(completedDays: 28, finalScore: 59);
      const passed = LevelCycleResult(completedDays: 28, finalScore: 60);
      const incomplete = LevelCycleResult(completedDays: 27, finalScore: 99);
      expect(failed.advancesToNextLevel, isFalse);
      expect(passed.advancesToNextLevel, isTrue);
      expect(incomplete.eligibleForFinalExam, isFalse);
      expect(incomplete.advancesToNextLevel, isFalse);
    });
  });
  group('Level exam scoring', () {
    test('adds the writing points only after seven non-empty lines', () {
      const scores = {
        LearningSkill.grammar: 15,
        LearningSkill.vocabulary: 15,
        LearningSkill.listening: 15,
        LearningSkill.reading: 15,
        LearningSkill.speaking: 20,
      };
      expect(
        LevelExamScoring.calculate(objectiveScores: scores, paragraphLines: 6),
        80,
      );
      expect(
        LevelExamScoring.calculate(objectiveScores: scores, paragraphLines: 7),
        100,
      );
    });

    test('rejects incomplete objective skill scores', () {
      expect(
        () => LevelExamScoring.calculate(
          objectiveScores: const {LearningSkill.grammar: 15},
          paragraphLines: 7,
        ),
        throwsArgumentError,
      );
    });
  });

}
