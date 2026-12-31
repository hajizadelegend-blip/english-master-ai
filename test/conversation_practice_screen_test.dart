import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:english_master_ai/screens/conversation_practice_screen.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });
  testWidgets('scripted cafe conversation accepts replies and completes all turns', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: ConversationPracticeScreen()));
    expect(find.textContaining('What would you like to drink?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'A tea please');
    await tester.ensureVisible(find.text('Send reply'));
    await tester.tap(find.text('Send reply'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Good job!'), findsOneWidget);
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'A sandwich please');
    await tester.ensureVisible(find.text('Send reply'));
    await tester.tap(find.text('Send reply'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'No thank you');
    await tester.ensureVisible(find.text('Send reply'));
    await tester.tap(find.text('Send reply'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Conversation complete!'), findsOneWidget);
    expect(find.text('You: A tea please'), findsOneWidget);
    expect(find.text('You: A sandwich please'), findsOneWidget);
    expect(find.text('You: No thank you'), findsOneWidget);
  });
  testWidgets('airport role-play can be selected and completed', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: ConversationPracticeScreen()));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Airport'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Where are you flying today?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'I am flying to Dubai');
    await tester.ensureVisible(find.text('Send reply'));
    await tester.tap(find.text('Send reply'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Here you are');
    await tester.ensureVisible(find.text('Send reply'));
    await tester.tap(find.text('Send reply'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Yes, I have one bag');
    await tester.ensureVisible(find.text('Send reply'));
    await tester.tap(find.text('Send reply'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Conversation complete!'), findsOneWidget);
    expect(find.textContaining('airport role-play'), findsOneWidget);
  });

  testWidgets('hotel role-play accepts natural replies and completes', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: ConversationPracticeScreen()));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Hotel'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Yes, I have a reservation');
    await tester.ensureVisible(find.text('Send reply'));
    await tester.tap(find.text('Send reply'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Good job!'), findsOneWidget);
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'My name is Alex Smith');
    await tester.ensureVisible(find.text('Send reply'));
    await tester.tap(find.text('Send reply'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'A double room, please');
    await tester.ensureVisible(find.text('Send reply'));
    await tester.tap(find.text('Send reply'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Conversation complete!'), findsOneWidget);
    expect(find.textContaining('hotel role-play'), findsOneWidget);
  });

  testWidgets('keyword matching does not accept a keyword inside another word', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: ConversationPracticeScreen()));
    await tester.enterText(find.byType(TextField), 'A tea please');
    await tester.ensureVisible(find.text('Send reply'));
    await tester.tap(find.text('Send reply'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'A sandwich please');
    await tester.ensureVisible(find.text('Send reply'));
    await tester.tap(find.text('Send reply'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'I know the answer');
    await tester.ensureVisible(find.text('Send reply'));
    await tester.tap(find.text('Send reply'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Keep going.'), findsOneWidget);
  });

  testWidgets('completed scenario can be replayed without leaving the screen', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: ConversationPracticeScreen()));

    for (final answer in ['A tea please', 'A sandwich please', 'No thank you']) {
      await tester.enterText(find.byType(TextField), answer);
      await tester.ensureVisible(find.text('Send reply'));
    await tester.tap(find.text('Send reply'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }

    expect(find.text('Conversation complete!'), findsOneWidget);
    await tester.tap(find.text('Practise again'));
    await tester.pumpAndSettle();
    expect(find.text('Turn 1 of 3'), findsOneWidget);
    expect(find.textContaining('What would you like to drink?'), findsOneWidget);
    expect(find.text('You: A tea please'), findsNothing);
  });

  testWidgets('completed role-play invokes the optional cloud save callback', (tester) async {
    String? savedScenario;
    List<String>? savedReplies;
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: ConversationPracticeScreen(
        onCompleted: (scenario, replies) async {
          savedScenario = scenario;
          savedReplies = replies;
        },
      ),
    ));

    for (final answer in ['A tea please', 'A sandwich please', 'No thank you']) {
      await tester.enterText(find.byType(TextField), answer);
      await tester.ensureVisible(find.text('Send reply'));
    await tester.tap(find.text('Send reply'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }
    await tester.pumpAndSettle();

    expect(savedScenario, 'cafe');
    expect(savedReplies, ['A tea please', 'A sandwich please', 'No thank you']);
    expect(find.text('Saved to your account.'), findsOneWidget);
  });

}
