import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'package:english_master_ai/main.dart';
import 'package:english_master_ai/screens/auth_screen.dart';

void main() {
  testWidgets('app opens on registration screen', (tester) async {
    await tester.pumpWidget(const EnglishMasterAI());

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.text('ساخت حساب جدید'), findsOneWidget);
    expect(find.text('نام'), findsOneWidget);
    expect(find.text('نام خانوادگی'), findsOneWidget);
    expect(find.text('حساب گوگل'), findsOneWidget);
  });

  testWidgets('login mode hides name fields and shows email/password login',
      (tester) async {
    await tester.pumpWidget(const EnglishMasterAI());
    await tester.tap(find.text('ورود').last);
    await tester.pumpAndSettle();

    expect(find.text('خوش برگشتی!'), findsOneWidget);
    expect(find.text('نام خانوادگی'), findsNothing);
    expect(find.text('ایمیل'), findsOneWidget);
    expect(find.text('ورود به حساب'), findsOneWidget);
  });
}
