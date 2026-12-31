import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:english_master_ai/models/authenticated_user.dart';
import 'package:english_master_ai/screens/auth_screen.dart';
import 'package:english_master_ai/services/auth_service.dart';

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

  authServiceIntegrationTests();
}


class _FakeAuthService implements AuthService {
  AuthenticatedUser? signedInUser;
  String? lastEmail;
  bool googleCalled = false;
  String? resetEmail;
  bool verifyEmailCalled = false;
  bool failVerificationEmail = false;
  bool failSignOut = false;
  bool returnUnverifiedUser = false;
  bool returnUnverifiedEmailSignIn = false;
  bool returnUnverifiedGoogleUser = false;

  @override
  AuthenticatedUser? get currentUser => signedInUser;

  @override
  Stream<AuthenticatedUser?> get authStateChanges => Stream.value(signedInUser);

  @override
  Future<AuthenticatedUser> registerWithEmail({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
  }) async {
    lastEmail = email;
    return signedInUser = AuthenticatedUser(
      uid: 'test-user-1',
      email: email,
      displayName: '$firstName $lastName',
      emailVerified: !returnUnverifiedUser,
    );
  }

  @override
  Future<AuthenticatedUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    lastEmail = email;
    return signedInUser = AuthenticatedUser(
      uid: 'test-user-1',
      email: email,
      emailVerified: !returnUnverifiedEmailSignIn,
    );
  }

  @override
  Future<AuthenticatedUser> signInWithGoogle() async {
    googleCalled = true;
    return signedInUser = AuthenticatedUser(
      uid: 'google-user-1',
      email: 'google@example.com',
      emailVerified: !returnUnverifiedGoogleUser,
    );
  }

  @override
  Future<void> sendEmailVerification() async {
    verifyEmailCalled = true;
    if (failVerificationEmail) throw Exception('verification delivery failed');
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    resetEmail = email;
  }

  @override
  Future<void> signOut() async {
    if (failSignOut) throw Exception('provider sign-out failed');
    signedInUser = null;
  }
}

void authServiceIntegrationTests() {
  testWidgets('registration calls injected auth service and returns identity',
      (tester) async {
    final service = _FakeAuthService();
    AuthenticatedUser? received;
    await tester.pumpWidget(MaterialApp(
      home: AuthScreen(
        authService: service,
        onAuthenticated: (user) => received = user,
      ),
    ));

    await tester.enterText(find.byType(TextFormField).at(0), 'Sara');
    await tester.enterText(find.byType(TextFormField).at(1), 'Ahmadi');
    await tester.enterText(find.byType(TextFormField).at(2), 'sara@example.com');
    await tester.enterText(find.byType(TextFormField).at(3), 'secure-pass-123');
    await tester.ensureVisible(find.text('ساخت حساب').last);
    await tester.tap(find.text('ساخت حساب').last);
    await tester.pumpAndSettle();

    expect(service.lastEmail, 'sara@example.com');
    expect(received?.uid, 'test-user-1');
    expect(received?.displayName, 'Sara Ahmadi');
  });

  testWidgets('unverified registration requests verification and blocks access',
      (tester) async {
    final service = _FakeAuthService()..returnUnverifiedUser = true;
    AuthenticatedUser? received;
    await tester.pumpWidget(MaterialApp(
      home: AuthScreen(
        authService: service,
        onAuthenticated: (user) => received = user,
      ),
    ));

    await tester.enterText(find.byType(TextFormField).at(0), 'Sara');
    await tester.enterText(find.byType(TextFormField).at(1), 'Ahmadi');
    await tester.enterText(find.byType(TextFormField).at(2), 'sara@example.com');
    await tester.enterText(find.byType(TextFormField).at(3), 'secure-pass-123');
    await tester.ensureVisible(find.text('ساخت حساب').last);
    await tester.tap(find.text('ساخت حساب').last);
    await tester.pumpAndSettle();

    expect(service.verifyEmailCalled, isTrue);
    expect(service.signedInUser, isNull);
    expect(received, isNull);
    expect(
      find.text('ایمیل تأیید برایت ارسال شد. ایمیلت را تأیید کن و سپس دوباره وارد شو.'),
      findsOneWidget,
    );
  });

  testWidgets('unverified registration signs out even if verification email fails',
      (tester) async {
    final service = _FakeAuthService()
      ..returnUnverifiedUser = true
      ..failVerificationEmail = true;
    AuthenticatedUser? received;
    await tester.pumpWidget(MaterialApp(
      home: AuthScreen(
        authService: service,
        onAuthenticated: (user) => received = user,
      ),
    ));

    await tester.enterText(find.byType(TextFormField).at(0), 'Sara');
    await tester.enterText(find.byType(TextFormField).at(1), 'Ahmadi');
    await tester.enterText(find.byType(TextFormField).at(2), 'sara@example.com');
    await tester.enterText(find.byType(TextFormField).at(3), 'secure-pass-123');
    await tester.ensureVisible(find.text('ساخت حساب').last);
    await tester.tap(find.text('ساخت حساب').last);
    await tester.pumpAndSettle();

    expect(service.verifyEmailCalled, isTrue);
    expect(service.signedInUser, isNull);
    expect(received, isNull);
    expect(find.text('ایمیل تأیید ارسال نشد. کمی بعد دوباره تلاش کن.'), findsOneWidget);
  });

  testWidgets('unverified registration remains denied when provider sign-out fails',
      (tester) async {
    final service = _FakeAuthService()
      ..returnUnverifiedUser = true
      ..failVerificationEmail = true
      ..failSignOut = true;
    AuthenticatedUser? received;
    await tester.pumpWidget(MaterialApp(
      home: AuthScreen(
        authService: service,
        onAuthenticated: (user) => received = user,
      ),
    ));

    await tester.enterText(find.byType(TextFormField).at(0), 'Sara');
    await tester.enterText(find.byType(TextFormField).at(1), 'Ahmadi');
    await tester.enterText(find.byType(TextFormField).at(2), 'sara@example.com');
    await tester.enterText(find.byType(TextFormField).at(3), 'secure-pass-123');
    await tester.ensureVisible(find.text('ساخت حساب').last);
    await tester.tap(find.text('ساخت حساب').last);
    await tester.pumpAndSettle();

    expect(received, isNull);
    expect(find.text('ایمیل تأیید ارسال نشد. کمی بعد دوباره تلاش کن.'), findsOneWidget);
  });

  testWidgets('unverified email login requests verification and signs out',
      (tester) async {
    final service = _FakeAuthService()..returnUnverifiedEmailSignIn = true;
    AuthenticatedUser? received;
    await tester.pumpWidget(MaterialApp(
      home: AuthScreen(
        authService: service,
        onAuthenticated: (user) => received = user,
      ),
    ));

    await tester.tap(find.text('ورود').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'sara@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'secure-pass-123');
    await tester.ensureVisible(find.text('ورود به حساب'));
    await tester.tap(find.text('ورود به حساب'));
    await tester.pumpAndSettle();

    expect(service.verifyEmailCalled, isTrue);
    expect(service.signedInUser, isNull);
    expect(received, isNull);
    expect(
      find.text('ایمیل تأیید برایت ارسال شد. ایمیلت را تأیید کن و سپس دوباره وارد شو.'),
      findsOneWidget,
    );
  });

  testWidgets('forgot password sends reset request to provider', (tester) async {
    final service = _FakeAuthService();
    await tester.pumpWidget(MaterialApp(
      home: AuthScreen(authService: service),
    ));

    await tester.tap(find.text('ورود').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'sara@example.com');
    await tester.ensureVisible(find.text('رمز عبور را فراموش کرده‌ای؟'));
    await tester.tap(find.text('رمز عبور را فراموش کرده‌ای؟'));
    await tester.pumpAndSettle();

    expect(service.resetEmail, 'sara@example.com');
    expect(
      find.text('اگر حسابی با این ایمیل وجود داشته باشد، دستور بازیابی ارسال می‌شود.'),
      findsOneWidget,
    );
  });

  testWidgets('unverified Google identity is signed out and denied access',
      (tester) async {
    final service = _FakeAuthService()..returnUnverifiedGoogleUser = true;
    AuthenticatedUser? received;
    await tester.pumpWidget(MaterialApp(
      home: AuthScreen(
        authService: service,
        onAuthenticated: (user) => received = user,
      ),
    ));

    await tester.ensureVisible(find.text('حساب گوگل'));
    await tester.tap(find.text('حساب گوگل'));
    await tester.pumpAndSettle();

    expect(service.googleCalled, isTrue);
    expect(service.signedInUser, isNull);
    expect(received, isNull);
    expect(
      find.text('تأیید ایمیل حساب گوگل دریافت نشد؛ ورود امکان‌پذیر نیست.'),
      findsOneWidget,
    );
  });

  testWidgets('Google button calls injected provider', (tester) async {
    final service = _FakeAuthService();
    AuthenticatedUser? received;
    await tester.pumpWidget(MaterialApp(
      home: AuthScreen(
        authService: service,
        onAuthenticated: (user) => received = user,
      ),
    ));

    await tester.ensureVisible(find.text('حساب گوگل'));
    await tester.tap(find.text('حساب گوگل'));
    await tester.pumpAndSettle();

    expect(service.googleCalled, isTrue);
    expect(received?.uid, 'google-user-1');
  });
}
