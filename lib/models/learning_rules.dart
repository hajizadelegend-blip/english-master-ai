/// Core learning rules for English Master AI.
///
/// This model is intentionally independent of UI and storage so it can be
/// tested and later connected to the app's persistence layer.
enum LearningSkill { grammar, vocabulary, listening, reading, speaking, writing }

class LevelExamWeights {
  static const Map<LearningSkill, int> values = {
    LearningSkill.grammar: 15,
    LearningSkill.vocabulary: 15,
    LearningSkill.listening: 15,
    LearningSkill.reading: 15,
    LearningSkill.speaking: 20,
    LearningSkill.writing: 20,
  };

  static const int total = 100;
  static const int passMark = 60;
  static const int dailyPassMark = 70;

  static bool isValid(Map<LearningSkill, int> scores) {
    if (scores.length != values.length) return false;
    for (final skill in LearningSkill.values) {
      final score = scores[skill];
      if (score == null || score < 0 || score > values[skill]!) {
        return false;
      }
    }
    return true;
  }

  static int totalScore(Map<LearningSkill, int> scores) {
    if (!isValid(scores)) {
      throw ArgumentError('Scores must include valid values for all six skills.');
    }
    return scores.values.fold(0, (sum, score) => sum + score);
  }

  static bool passes(Map<LearningSkill, int> scores) =>
      totalScore(scores) >= passMark;
}


/// Calculates the level exam score. The writing score is awarded only when
/// the learner submits at least seven non-empty paragraph lines. This is a
/// structural check, not an assessment of writing quality.
class LevelExamScoring {
  static int calculate({
    required Map<LearningSkill, int> objectiveScores,
    required int paragraphLines,
  }) {
    const objectiveSkills = <LearningSkill>{
      LearningSkill.grammar,
      LearningSkill.vocabulary,
      LearningSkill.listening,
      LearningSkill.reading,
      LearningSkill.speaking,
    };
    if (objectiveScores.length != objectiveSkills.length ||
        !objectiveScores.keys.toSet().containsAll(objectiveSkills)) {
      throw ArgumentError('Scores must include all five non-writing skills.');
    }
    for (final skill in objectiveSkills) {
      final score = objectiveScores[skill]!;
      if (score < 0 || score > LevelExamWeights.values[skill]!) {
        throw ArgumentError.value(score, skill.name, 'Score is outside its weight.');
      }
    }
    final writingScore = paragraphLines >= 7
        ? LevelExamWeights.values[LearningSkill.writing]!
        : 0;
    return objectiveScores.values.fold(0, (sum, value) => sum + value) +
        writingScore;
  }
}

/// A final exam may only draw questions from material actually taught
/// and studied by this learner during the current level.
class ExamEligibility {
  final Set<String> taughtContentIds;
  final Set<String> studiedContentIds;

  const ExamEligibility({
    required this.taughtContentIds,
    required this.studiedContentIds,
  });

  bool canAppearInFinalExam(String contentId) =>
      taughtContentIds.contains(contentId) &&
      studiedContentIds.contains(contentId);

  Set<String> get eligibleContentIds =>
      taughtContentIds.intersection(studiedContentIds);
}

/// Result of a daily test. A learner below 70 repeats targeted practice
/// and does not unlock the next day.
class DailyTestResult {
  final int score;

  const DailyTestResult(this.score)
      : assert(score >= 0 && score <= 100);

  bool get passed => score >= LevelExamWeights.dailyPassMark;
  bool get unlocksNextDay => passed;
}

/// Level cycle outcome: 28 days, then a final exam.
/// A score below 60 repeats the same level.
class LevelCycleResult {
  final int completedDays;
  final int finalScore;

  const LevelCycleResult({
    required this.completedDays,
    required this.finalScore,
  })  : assert(completedDays >= 0 && completedDays <= 28),
        assert(finalScore >= 0 && finalScore <= 100);

  bool get eligibleForFinalExam => completedDays == 28;
  bool get advancesToNextLevel =>
      eligibleForFinalExam && finalScore >= LevelExamWeights.passMark;
}
