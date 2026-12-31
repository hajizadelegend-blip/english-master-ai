import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:english_master_ai/services/gamification_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('awards lesson XP once even if completion is repeated', () async {
    final game = await GamificationStore.open(userKey: 'game-user');
    final date = DateTime(2026, 12, 28, 10);

    expect(await game.awardActivity(day: 1, activityId: 'vocabulary', now: date), isTrue);
    expect(await game.awardActivity(day: 1, activityId: 'vocabulary', now: date), isFalse);
    expect(game.profile.xp, 10);
    expect(game.profile.level, 1);
    expect(game.profile.completedActivities, 1);
  });

  test('increments streak on consecutive study dates and resets after a gap', () async {
    final game = await GamificationStore.open(userKey: 'streak-user');

    await game.awardActivity(day: 1, activityId: 'vocabulary', now: DateTime(2026, 12, 27, 9));
    await game.awardActivity(day: 1, activityId: 'grammar', now: DateTime(2026, 12, 28, 9));
    expect(game.profile.streakDays, 2);

    await game.awardActivity(day: 1, activityId: 'reading', now: DateTime(2026, 12, 30, 9));
    expect(game.profile.streakDays, 1);
  });

  test('awards a one-time 50 XP daily pass bonus', () async {
    final game = await GamificationStore.open(userKey: 'pass-user');

    expect(await game.awardDailyPass(day: 1), isTrue);
    expect(await game.awardDailyPass(day: 1), isFalse);
    expect(game.profile.xp, 50);
    expect(game.profile.level, 1);
  });


  test('hearts are spent safely and gems are earned', () async {
    final game = await GamificationStore.open(userKey: 'hearts-gems-user');

    expect(game.profile.hearts, 5);
    expect(game.profile.gems, 0);
    expect(await game.spendHeart(), isTrue);
    expect(game.profile.hearts, 4);
    await game.restoreHearts(amount: 2);
    expect(game.profile.hearts, 5);
    await game.awardGems(12);
    expect(game.profile.gems, 12);
    expect(await game.spendGems(20), isFalse);
    expect(await game.spendGems(5), isTrue);
    expect(game.profile.gems, 7);

    for (var i = 0; i < 5; i++) {
      expect(await game.spendHeart(), isTrue);
    }
    expect(await game.spendHeart(), isFalse);
    expect(game.profile.hearts, 0);
  });

  test('levels up for every 100 XP', () async {
    final game = await GamificationStore.open(userKey: 'level-user');
    for (var day = 1; day <= 10; day++) {
      await game.awardActivity(day: day, activityId: 'vocabulary', now: DateTime(2026, 12, day));
    }
    expect(game.profile.xp, 100);
    expect(game.profile.level, 2);
    expect(game.profile.xpIntoLevel, 0);
  });
  test('daily quest grants 10 gems once after three activities', () async {
    final game = await GamificationStore.open(userKey: 'daily-quest-user');
    final today = DateTime(2026, 12, 29, 10);
    await game.awardActivity(day: 1, activityId: 'vocabulary', now: today);
    await game.awardActivity(day: 1, activityId: 'grammar', now: today);
    expect(await game.claimDailyQuestReward(now: today), isFalse);
    await game.awardActivity(day: 1, activityId: 'reading', now: today);
    expect(game.profileAt(today).dailyActivities, 3);
    expect(game.profileAt(today).dailyQuestClaimed, isFalse);
    expect(await game.claimDailyQuestReward(now: today), isTrue);
    expect(game.profile.gems, 10);
    expect(game.profileAt(today).dailyQuestClaimed, isTrue);
    expect(await game.claimDailyQuestReward(now: today), isFalse);
    expect(game.profile.gems, 10);
    expect(game.profileAt(today).dailyActivities, 3);
  });
}
