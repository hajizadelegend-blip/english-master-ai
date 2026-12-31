import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:english_master_ai/models/learning_rules.dart';
import 'package:english_master_ai/screens/main_dashboard.dart';
import 'package:english_master_ai/services/learning_progress_store.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('dashboard displays saved daily progress and skill mistakes',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await LearningProgressStore.open(userKey: 'dashboard-user');
    await store.markActivityComplete(1, 'vocabulary');
    await store.markActivityComplete(1, 'grammar');
    await store.markActivityComplete(1, 'listening');
    await store.recordWrongAnswer(skill: LearningSkill.grammar, day: 1, activityId: 'grammar', prompt: 'Choose the correct sentence.', selectedAnswer: 'She are happy.', correctAnswer: 'She is happy.');
    await store.recordMistake(LearningSkill.speaking);

    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(home: MainDashboard(userKey: 'dashboard-user')),
    );
    await tester.pumpAndSettle();

    expect(find.text('50%'), findsOneWidget);
    await tester.ensureVisible(find.text('Daily quest'));
    await tester.pumpAndSettle();
    expect(find.text('Daily quest'), findsOneWidget);
    await tester.ensureVisible(find.text('Lion achievements'));
    await tester.pumpAndSettle();
    expect(find.text('Lion achievements'), findsOneWidget);
    expect(find.text('First steps'), findsOneWidget);

    await tester.tap(find.text('Learning').first);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Mistake review'), 250, scrollable: find.byType(Scrollable).last);
    expect(find.text('Mistake review'), findsOneWidget);
    expect(find.text('Recent incorrect answers'), findsOneWidget);
    expect(find.text('Choose the correct sentence.'), findsOneWidget);
    expect(find.text('Your answer: She are happy.'), findsOneWidget);
    expect(find.text('Correct answer: She is happy.'), findsOneWidget);
    expect(find.text('Grammar'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Speaking'), 250);
    expect(find.text('Speaking'), findsOneWidget);
    expect(find.text('1 recorded mistakes'), findsNWidgets(2));
  });

  testWidgets('dashboard does not invent progress without a user key',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: MainDashboard()));
    await tester.pumpAndSettle();

    expect(find.text('0%'), findsOneWidget);
    expect(find.text('0 of 28 days completed'), findsOneWidget);
  });
  testWidgets('settings sign out tile invokes the supplied callback', (tester) async {
    SharedPreferences.setMockInitialValues({});
    var signOutCalled = false;

    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: MainDashboard(
        userKey: 'settings-user',
        onSignOut: () => signOutCalled = true,
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Setting').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(signOutCalled, isTrue);
  });

}
