import 'package:cloud_functions/cloud_functions.dart';

class CloudStoryResult {
  const CloudStoryResult({required this.passed, required this.score, required this.rewarded, required this.gems});
  final bool passed;
  final int score;
  final bool rewarded;
  final int? gems;

  static CloudStoryResult fromCallableData(Object? value) {
    if (value is! Map || value['passed'] is! bool || value['score'] is! int || value['rewarded'] is! bool) {
      throw const FormatException('Invalid story completion response.');
    }
    final gems = value['gems'];
    if (gems != null && (gems is! int || gems < 0)) throw const FormatException('Invalid story wallet balance.');
    return CloudStoryResult(passed: value['passed'] as bool, score: value['score'] as int, rewarded: value['rewarded'] as bool, gems: gems as int?);
  }
}

class FirebaseStoryRepository {
  FirebaseStoryRepository(this._functions);
  final FirebaseFunctions _functions;
  factory FirebaseStoryRepository.open() => FirebaseStoryRepository(FirebaseFunctions.instance);

  Future<CloudStoryResult> complete({required String storyId, required List<int> answers}) async {
    final result = await _functions.httpsCallable('completeMyStory').call({
      'storyId': storyId,
      'answers': answers,
    });
    return CloudStoryResult.fromCallableData(result.data);
  }
}
