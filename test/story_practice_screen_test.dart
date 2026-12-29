import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:english_master_ai/screens/story_practice_screen.dart';
import 'package:english_master_ai/services/gamification_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('story advances through three scenes and awards first-completion gems',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(
      home: StoryPracticeScreen(userKey: 'story-test-user'),
    ));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.textContaining('A visit to the bookshop'));
    await tester.pumpAndSettle();

    expect(find.textContaining('A visit to the bookshop'), findsOneWidget);
    expect(find.text('What is the best reply if you want to buy a book?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'I would like a book please');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check my sentence'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nice work! You used the key words.'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('I would like a book, please.'), 180, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('I would like a book, please.'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('A dictionary, please.'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('It is five dollars.'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Finish story'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish story'));
    await tester.pumpAndSettle();

    expect(find.text('Story completed!'), findsOneWidget);
    expect(find.text('You answered 3 of 3 questions correctly.'), findsOneWidget);
    final game = await GamificationStore.open(userKey: 'story-test-user');
    expect(game.profile.gems, 5);

    await tester.ensureVisible(find.text('Try the café story'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try the café story'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.textContaining('A morning at Sunny Café'));
    await tester.pumpAndSettle();
    expect(find.textContaining('A morning at Sunny Café'), findsOneWidget);
    expect(find.text('How do you politely order tea?'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Tea, please.'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Tea, please.'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sugar, please.'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nothing else, thank you.'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Finish story'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish story'));
    await tester.pumpAndSettle();

    expect(find.text('Story completed!'), findsOneWidget);
    final afterCafe = await GamificationStore.open(userKey: 'story-test-user');
    expect(afterCafe.profile.gems, 10);

    final nextStoryButton = find.byKey(const ValueKey('story-next-1'));
    expect(nextStoryButton, findsOneWidget);
    await tester.ensureVisible(nextStoryButton);
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(nextStoryButton));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.textContaining('At the airport'), findsOneWidget);
    expect(find.text('What should you say when you hand over your passport?'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Here you are.'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Here you are.'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I have one bag.'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thank you very much.'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Finish story'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish story'));
    await tester.pumpAndSettle();

    final afterAirport = await GamificationStore.open(userKey: 'story-test-user');
    expect(afterAirport.profile.gems, 15);
  });

  testWidgets('story does not award gems when fewer than two answers are correct',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(
      home: StoryPracticeScreen(userKey: 'story-failed-user'),
    ));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('I am from Herat.'), 180, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('I am from Herat.'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('A storybook, please.'), 180, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('A storybook, please.'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('It is very hungry.'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Finish story'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish story'));
    await tester.pumpAndSettle();

    expect(find.text('Story completed!'), findsOneWidget);
    expect(find.textContaining('Keep practising: answer at least two questions correctly'), findsOneWidget);
    final game = await GamificationStore.open(userKey: 'story-failed-user');
    expect(game.profile.gems, 0);
  });

  testWidgets('story can be replayed without awarding duplicate gems',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final game = await GamificationStore.open(userKey: 'story-replay-user');
    await game.awardGems(5);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('english_master_story_bookshop_completed_story-replay-user', true);

    await tester.pumpWidget(const MaterialApp(
      home: StoryPracticeScreen(userKey: 'story-replay-user'),
    ));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('I would like a book, please.'), 180, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('I would like a book, please.'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A dictionary, please.'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('It is five dollars.'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Finish story'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish story'));
    await tester.pumpAndSettle();

    final refreshed = await GamificationStore.open(userKey: 'story-replay-user');
    expect(refreshed.profile.gems, 5);
  });
}
