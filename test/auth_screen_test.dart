import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:english_master_ai/screens/auth_screen.dart';

void main() {
  Widget app() => const MaterialApp(home: AuthScreen());

  testWidgets('registration form is shown on first launch', (tester) async {
    await tester.pumpWidget(app());

    expect(find.text('ساخت حساب جدید'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(4));
    expect(find.text('حساب گوگل'), findsOneWidget);
  });

  testWidgets('switching to login hides name fields', (tester) async {
    await tester.pumpWidget(app());

    await tester.tap(find.text('ورود').first);
    await tester.pumpAndSettle();

    expect(find.text('خوش برگشتی!'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
  });

  testWidgets('invalid registration input is rejected locally', (tester) async {
    await tester.pumpWidget(app());

    await tester.ensureVisible(find.text('ساخت حساب').last);
    await tester.tap(find.text('ساخت حساب').last);
    await tester.pumpAndSettle();

    expect(find.text('نام را وارد کن'), findsOneWidget);
    expect(find.text('نام خانوادگی را وارد کن'), findsOneWidget);
    expect(find.text('ایمیل معتبر وارد کن'), findsOneWidget);
    expect(find.text('رمز عبور حداقل ۸ کاراکتر باشد'), findsOneWidget);
    expect(find.textContaining('هنوز به سرویس احراز هویت وصل نشده است'), findsNothing);
  });
}
