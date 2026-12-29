import 'package:flutter/material.dart';

import '../models/authenticated_user.dart';
import '../services/auth_service.dart';

/// Compact authentication UI foundation for English Master AI.
///
/// Authentication is intentionally not simulated here. Connect this screen to
/// Firebase Auth (or another trusted identity provider) before enabling access.
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    this.authService = const UnconfiguredAuthService(),
    this.onAuthenticated,
  });

  final AuthService authService;
  final ValueChanged<AuthenticatedUser>? onAuthenticated;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isRegister = true;
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submitEmail() async {
    if (_isLoading || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isLoading = true);
    try {
      final user = _isRegister
          ? await widget.authService.registerWithEmail(
              email: _email.text.trim(),
              password: _password.text,
              firstName: _firstName.text.trim(),
              lastName: _lastName.text.trim(),
            )
          : await widget.authService.signInWithEmail(
              email: _email.text.trim(),
              password: _password.text,
            );
      if (!mounted) return;
      if (!user.emailVerified) {
        var verificationSent = false;
        try {
          await widget.authService.sendEmailVerification();
          verificationSent = true;
        } catch (_) {
          // Keep the failure generic; still close the unverified session below.
        }
        // Best-effort cleanup: even if provider sign-out fails, this screen
        // never invokes onAuthenticated for an unverified identity and the
        // session router independently rejects unverified auth snapshots.
        try {
          await widget.authService.signOut();
        } catch (_) {
          // Keep the verification result generic and access denied locally.
        }
        if (!mounted) return;
        _showMessage(
          verificationSent
              ? 'ایمیل تأیید برایت ارسال شد. ایمیلت را تأیید کن و سپس دوباره وارد شو.'
              : 'ایمیل تأیید ارسال نشد. کمی بعد دوباره تلاش کن.',
        );
        return;
      }
      widget.onAuthenticated?.call(user);
      if (widget.onAuthenticated == null) {
        _showMessage('ورود تأیید شد؛ صفحهٔ بعدی باید به برنامه متصل شود.');
      }
    } catch (error) {
      if (!mounted) return;
      _showMessage(error is AuthNotConfiguredException
          ? 'سرویس ورود هنوز پیکربندی نشده است.'
          : 'ورود انجام نشد. اطلاعات را بررسی و دوباره تلاش کن.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submitGoogle() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final user = await widget.authService.signInWithGoogle();
      if (!mounted) return;
      if (!user.emailVerified) {
        try {
          await widget.authService.signOut();
        } catch (_) {
          // The router still rejects unverified provider snapshots.
        }
        if (!mounted) return;
        _showMessage('تأیید ایمیل حساب گوگل دریافت نشد؛ ورود امکان‌پذیر نیست.');
        return;
      }
      widget.onAuthenticated?.call(user);
      if (widget.onAuthenticated == null) {
        _showMessage('ورود گوگل تأیید شد؛ صفحهٔ بعدی باید به برنامه متصل شود.');
      }
    } catch (error) {
      if (!mounted) return;
      _showMessage(error is AuthNotConfiguredException
          ? 'ورود گوگل هنوز پیکربندی نشده است.'
          : 'ورود با گوگل انجام نشد. دوباره تلاش کن.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resetPassword() async {
    if (_isLoading) return;
    final email = _email.text.trim();
    if (!email.contains('@') || email.startsWith('@') || email.endsWith('@')) {
      _showMessage('ابتدا ایمیل معتبرت را وارد کن.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await widget.authService.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      // Provider responses should not reveal whether an account exists.
      _showMessage('اگر حسابی با این ایمیل وجود داشته باشد، دستور بازیابی ارسال می‌شود.');
    } catch (error) {
      if (!mounted) return;
      _showMessage(error is AuthNotConfiguredException
          ? 'سرویس بازیابی رمز هنوز پیکربندی نشده است.'
          : 'درخواست بازیابی انجام نشد. کمی بعد دوباره تلاش کن.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  InputDecoration _decoration(String hint, IconData icon) => InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, size: 19, color: const Color(0xFF6685B8)),
        filled: true,
        fillColor: const Color(0xFFF3F7FF),
        contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE4ECFA)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF3679E8), width: 1.4),
        ),
      );

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF102B59);
    const blue = Color(0xFF3478E5);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FF),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(21),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF65A4FF), Color(0xFF245CCB)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: blue.withValues(alpha: .24),
                          blurRadius: 20,
                          offset: const Offset(0, 9),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.auto_awesome_rounded,
                        color: Colors.white, size: 30),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'English Master AI',
                    style: TextStyle(
                      color: navy,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.5,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'هر روز یک قدم به انگلیسی روان نزدیک‌تر شو',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF7283A0), fontSize: 12.5),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: EdgeInsets.all(MediaQuery.sizeOf(context).width >= 600 ? 26 : 19),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(23),
                      border: Border.all(color: const Color(0xFFE8EEF9)),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF173C78).withValues(alpha: .07),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _isRegister ? 'ساخت حساب جدید' : 'خوش برگشتی!',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: navy,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _isRegister
                              ? 'برای شروع مسیر یادگیری ثبت‌نام کن'
                              : 'برای ادامه یادگیری وارد حساب شو',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Color(0xFF8794AA), fontSize: 11.5),
                        ),
                        const SizedBox(height: 17),
                        SegmentedButton<bool>(
                          showSelectedIcon: false,
                          style: ButtonStyle(
                            textStyle: const WidgetStatePropertyAll(
                              TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                            padding: const WidgetStatePropertyAll(
                              EdgeInsets.symmetric(vertical: 9),
                            ),
                            backgroundColor: WidgetStateProperty.resolveWith(
                              (states) => states.contains(WidgetState.selected)
                                  ? const Color(0xFFEAF2FF)
                                  : Colors.white,
                            ),
                            foregroundColor: WidgetStateProperty.resolveWith(
                              (states) => states.contains(WidgetState.selected)
                                  ? blue
                                  : const Color(0xFF77869F),
                            ),
                          ),
                          segments: const [
                            ButtonSegment(value: true, label: Text('ثبت‌نام')),
                            ButtonSegment(value: false, label: Text('ورود')),
                          ],
                          selected: {_isRegister},
                          onSelectionChanged: (value) {
                            setState(() => _isRegister = value.first);
                          },
                        ),
                        const SizedBox(height: 15),
                        Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              if (_isRegister) ...[
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    final firstNameField = TextFormField(
                                      controller: _firstName,
                                      textDirection: TextDirection.rtl,
                                      decoration: _decoration('نام', Icons.person_outline),
                                      validator: (v) => _isRegister && (v == null || v.trim().isEmpty)
                                          ? 'نام را وارد کن' : null,
                                    );
                                    final lastNameField = TextFormField(
                                      controller: _lastName,
                                      textDirection: TextDirection.rtl,
                                      decoration: _decoration('نام خانوادگی', Icons.badge_outlined),
                                      validator: (v) => _isRegister && (v == null || v.trim().isEmpty)
                                          ? 'نام خانوادگی را وارد کن' : null,
                                    );
                                    if (constraints.maxWidth < 360) {
                                      return Column(
                                        children: [
                                          firstNameField,
                                          const SizedBox(height: 10),
                                          lastNameField,
                                        ],
                                      );
                                    }
                                    return Row(
                                      children: [
                                        Expanded(child: firstNameField),
                                        const SizedBox(width: 9),
                                        Expanded(child: lastNameField),
                                      ],
                                    );
                                  },
                                ),
                                const SizedBox(height: 10),
                              ],
                              TextFormField(
                                controller: _email,
                                keyboardType: TextInputType.emailAddress,
                                decoration: _decoration('ایمیل', Icons.mail_outline),
                                validator: (v) => v == null || !v.contains('@')
                                    ? 'ایمیل معتبر وارد کن' : null,
                              ),
                              const SizedBox(height: 10),
                              if (!_isRegister)
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: TextButton(
                                    onPressed: _isLoading ? null : _resetPassword,
                                    child: const Text(
                                      'رمز عبور را فراموش کرده‌ای؟',
                                      style: TextStyle(fontSize: 11.5),
                                    ),
                                  ),
                                ),
                              TextFormField(
                                controller: _password,
                                obscureText: _obscurePassword,
                                decoration: _decoration('رمز عبور', Icons.lock_outline).copyWith(
                                  suffixIcon: IconButton(
                                    icon: Icon(_obscurePassword
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined, size: 19),
                                    onPressed: () => setState(
                                        () => _obscurePassword = !_obscurePassword),
                                  ),
                                ),
                                validator: (v) => v == null || v.length < 8
                                    ? 'رمز عبور حداقل ۸ کاراکتر باشد' : null,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 15),
                        SizedBox(
                          height: 46,
                          child: FilledButton(
                            onPressed: _isLoading ? null : _submitEmail,
                            style: FilledButton.styleFrom(
                              backgroundColor: blue,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                              elevation: 0,
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 19, height: 19,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white))
                                : Text(_isRegister ? 'ساخت حساب' : 'ورود به حساب',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700, fontSize: 13)),
                          ),
                        ),
                        const SizedBox(height: 13),
                        const Row(
                          children: [
                            Expanded(child: Divider(color: Color(0xFFE8EDF6))),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 10),
                              child: Text('یا ادامه با',
                                  style: TextStyle(
                                      color: Color(0xFF9AA6B8), fontSize: 11)),
                            ),
                            Expanded(child: Divider(color: Color(0xFFE8EDF6))),
                          ],
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _isLoading ? null : _submitGoogle,
                          icon: const Icon(Icons.g_mobiledata_rounded,
                              size: 25, color: Color(0xFF4285F4)),
                          label: const Text('حساب گوگل',
                              style: TextStyle(
                                  color: navy, fontWeight: FontWeight.w700)),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(43),
                            side: const BorderSide(color: Color(0xFFE3EAF5)),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 13),
                  const Text(
                    'با ورود، شرایط استفاده و حریم خصوصی را می‌پذیری.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFFA0AABD), fontSize: 10),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
