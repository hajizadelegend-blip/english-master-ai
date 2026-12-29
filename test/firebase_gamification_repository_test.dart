import 'package:flutter_test/flutter_test.dart';
import 'package:english_master_ai/services/firebase_gamification_repository.dart';

void main() {
  group('CloudGamificationState', () {
    test('parses a valid callable response', () {
      final state = CloudGamificationState.fromCallableData({
        'xp': 120,
        'completedActivityCount': 12,
        'dailyActivities': 3,
        'dailyQuestClaimed': true,
      });
      expect(state.level, 2);
      expect(state.xpIntoLevel, 20);
      expect(state.dailyActivities, 3);
      expect(state.dailyQuestClaimed, isTrue);
    });

    test('rejects missing or negative counters', () {
      expect(
        () => CloudGamificationState.fromCallableData({
          'xp': -1,
          'completedActivityCount': 1,
          'dailyActivities': 0,
          'dailyQuestClaimed': false,
        }),
        throwsFormatException,
      );
      expect(
        () => CloudGamificationState.fromCallableData({
          'xp': 1,
          'completedActivityCount': 1,
          'dailyActivities': 0,
        }),
        throwsFormatException,
      );
    });
  });
}
