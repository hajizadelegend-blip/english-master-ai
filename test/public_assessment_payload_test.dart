import 'package:flutter_test/flutter_test.dart';
import 'package:english_master_ai/services/public_assessment_payload.dart';

const expectedPoints = <String, int>{
  'Grammar': 15,
  'Vocabulary': 15,
  'Listening': 15,
};

Map<String, Object> question(String id, String category, int points) => {
  'id': id,
  'category': category,
  'prompt': 'Choose the correct answer.',
  'options': ['A', 'B', 'C'],
  'points': points,
};

Map<String, Object> validPayload() => {
  'questions': [
    question('q-grammar', 'Grammar', 15),
    question('q-vocabulary', 'Vocabulary', 15),
    question('q-listening', 'Listening', 15),
  ],
};

void main() {
  test('parses a complete public question set without answer keys', () {
    final result = parsePublicAssessmentQuestions(
      validPayload(),
      expectedPoints: expectedPoints,
      expectedCount: 3,
    );

    expect(result, hasLength(3));
    expect(result.map((item) => item.id), [
      'q-grammar',
      'q-vocabulary',
      'q-listening',
    ]);
    expect(result.first.options, ['A', 'B', 'C']);
    expect(result.first.points, 15);
  });

  test('rejects a missing or malformed question collection', () {
    expect(
      () => parsePublicAssessmentQuestions(
        {'questions': 'not-a-list'},
        expectedPoints: expectedPoints,
        expectedCount: 3,
      ),
      throwsFormatException,
    );
  });

  test('rejects duplicate question IDs and skill categories', () {
    final duplicateId = validPayload();
    duplicateId['questions'] = [
      question('same-id', 'Grammar', 15),
      question('same-id', 'Vocabulary', 15),
      question('q-listening', 'Listening', 15),
    ];
    expect(
      () => parsePublicAssessmentQuestions(
        duplicateId,
        expectedPoints: expectedPoints,
        expectedCount: 3,
      ),
      throwsFormatException,
    );

    final duplicateCategory = validPayload();
    duplicateCategory['questions'] = [
      question('q1', 'Grammar', 15),
      question('q2', 'Grammar', 15),
      question('q3', 'Listening', 15),
    ];
    expect(
      () => parsePublicAssessmentQuestions(
        duplicateCategory,
        expectedPoints: expectedPoints,
        expectedCount: 3,
      ),
      throwsFormatException,
    );
  });

  test('rejects invalid points, empty options and wrong option counts', () {
    final wrongPoints = validPayload();
    (wrongPoints['questions'] as List)[0] =
        question('q-grammar', 'Grammar', 20);
    expect(
      () => parsePublicAssessmentQuestions(
        wrongPoints,
        expectedPoints: expectedPoints,
        expectedCount: 3,
      ),
      throwsFormatException,
    );

    final badOptions = validPayload();
    (badOptions['questions'] as List)[1] = {
      ...question('q-vocabulary', 'Vocabulary', 15),
      'options': ['A', '', 'C'],
    };
    expect(
      () => parsePublicAssessmentQuestions(
        badOptions,
        expectedPoints: expectedPoints,
        expectedCount: 3,
      ),
      throwsFormatException,
    );
  });

  test('rejects an incomplete skill set', () {
    final payload = validPayload();
    (payload['questions'] as List).removeLast();
    expect(
      () => parsePublicAssessmentQuestions(
        payload,
        expectedPoints: expectedPoints,
        expectedCount: 3,
      ),
      throwsFormatException,
    );
  });
}
