import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:english_master_ai/screens/auth_screen.dart';

void main() {
  Widget app() => const MaterialApp(home: AuthScreen());

  testWidgets('registration form is shown on first launch', (tester) async {
    await tester.pumpWidget(app());

    expect(find.text('ساخت حساب جدید'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'نام'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'نام خانوادگی'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'ایمیل'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'رمز عبور'), findsOneWidget);
    expect(find.text('حساب گوگل'), findsOneWidget);
  });

  testWidgets('switching to login hides name fields', (tester) async {
    await tester.pumpWidget(app());

    await tester.tap(find.text('ورود').first);
    await tester.pumpAndSettle();

    expect(find.text('خوش برگشتی!'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'نام'), findsNothing);
    expect(find.widgetWithText(TextFormField, 'نام خانوادگی'), findsNothing);
    expect(find.widgetWithText(TextFormField, 'ایمیل'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'رمز عبور'), findsOneWidget);
  });

  testWidgets('invalid registration input is rejected locally', (tester) async {
    await tester.pumpWidget(app());

    await tester.tap(find.text('ساخت حساب').last);
    await tester.pumpAndSettle();

    expect(find.text('نام را وارد کن'), findsOneWidget);
    expect(find.text('نام خانوادگی را وارد کن'), findsOneWidget);
    expect(find.text('ایمیل معتبر وارد کن'), findsOneWidget);
    expect(find.text('رمز عبور حداقل ۸ کاراکتر باشد'), findsOneWidget);
    expect(find.textContaining('هنوز به سرویس احراز هویت وصل نشده است'), findsNothing);
  });
}
