import 'package:flutter_test/flutter_test.dart';
import 'package:english_master_ai/services/firebase_story_repository.dart';

void main() {
  group('CloudStoryResult', () {
    test('parses a first-completion reward', () {
      final result = CloudStoryResult.fromCallableData({
        'passed': true, 'score': 3, 'rewarded': true, 'gems': 25,
      });
      expect(result.passed, isTrue);
      expect(result.score, 3);
      expect(result.rewarded, isTrue);
      expect(result.gems, 25);
    });

    test('parses a failed attempt without a wallet balance', () {
      final result = CloudStoryResult.fromCallableData({
        'passed': false, 'score': 1, 'rewarded': false, 'gems': null,
      });
      expect(result.passed, isFalse);
      expect(result.gems, isNull);
    });

    test('rejects malformed callable responses', () {
      expect(
        () => CloudStoryResult.fromCallableData({'passed': true, 'score': -1, 'rewarded': false}),
        throwsFormatException,
      );
    });
  });
}
