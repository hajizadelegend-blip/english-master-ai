/// Validates public assessment payloads returned by trusted callable functions.
///
/// This parser deliberately contains no answer-key field: correct answers must
/// remain exclusively on the server.
class PublicAssessmentQuestion {
  const PublicAssessmentQuestion({
    required this.id,
    required this.category,
    required this.prompt,
    required this.options,
    required this.points,
  });

  final String id;
  final String category;
  final String prompt;
  final List<String> options;
  final int points;
}

List<PublicAssessmentQuestion> parsePublicAssessmentQuestions(
  Object? payload, {
  required Map<String, int> expectedPoints,
  required int expectedCount,
}) {
  if (payload is! Map || payload['questions'] is! List) {
    throw const FormatException('Invalid assessment response.');
  }

  final questions = <PublicAssessmentQuestion>[];
  final ids = <String>{};
  final categories = <String>{};

  for (final item in payload['questions'] as List) {
    if (item is! Map ||
        item['id'] is! String ||
        item['category'] is! String ||
        item['prompt'] is! String ||
        item['options'] is! List ||
        item['points'] is! int) {
      throw const FormatException('Invalid assessment question.');
    }

    final id = item['id'] as String;
    final category = item['category'] as String;
    final prompt = item['prompt'] as String;
    final rawOptions = item['options'] as List;
    final points = item['points'] as int;

    if (id.trim().isEmpty ||
        !ids.add(id) ||
        !categories.add(category) ||
        prompt.trim().isEmpty ||
        rawOptions.length != 3 ||
        rawOptions.any((option) => option is! String || option.trim().isEmpty) ||
        expectedPoints[category] != points) {
      throw const FormatException('Assessment question content is invalid.');
    }

    questions.add(PublicAssessmentQuestion(
      id: id,
      category: category,
      prompt: prompt,
      options: rawOptions.cast<String>(),
      points: points,
    ));
  }

  if (questions.length != expectedCount ||
      categories.length != expectedPoints.length) {
    throw const FormatException('Assessment question set is incomplete.');
  }
  return questions;
}
