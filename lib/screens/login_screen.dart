import 'package:flutter/services.dart' show AutofillHints;
import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../utils/format.dart';
import '../widgets/app_widgets.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/motion.dart';
import 'main_shell.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  final bool sessionExpired;
  const LoginScreen({super.key, this.sessionExpired = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.sessionExpired) _error = 'Your session has expired. Please sign in again.';
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthService.login(_email.text, _password.text);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(smoothRoute(const MainShell()), (_) => false);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.displayMessage);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openRegister() async {
    final email = await Navigator.of(context).push<String>(smoothRoute<String>(const RegisterScreen()));
    if (email != null && mounted) {
      setState(() {
        _email.text = email;
        _password.clear();
        _error = null;
      });
      showSnack(context, 'Account created. Please sign in.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.mist,
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            WaveHeader(
              height: 320,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 40),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const FadeSlideIn(
                          distance: 14,
                          child: Hero(tag: 'brand-logo', child: BrandLogo(size: 76)),
                        ),
                        const SizedBox(height: 14),
                        const FadeSlideIn(
                          index: 1,
                          distance: 14,
                          child: Text('SwimEase',
                              style: TextStyle(fontSize: 31, fontWeight: FontWeight.w800, color: Colors.white)),
                        ),
                        const SizedBox(height: 4),
                        FadeSlideIn(
                          index: 2,
                          distance: 14,
                          child: Text('Entry tickets and pool rental',
                              style: TextStyle(fontSize: 13.5, color: Colors.white.withValues(alpha: 0.85))),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const FadeSlideIn(
                        index: 3,
                        distance: 18,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Sign in',
                                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.ink)),
                            SizedBox(height: 4),
                            Text('Sign in to your SwimEase account.',
                                style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      AuthError(_error),
                      FadeSlideIn(
                        index: 4,
                        distance: 18,
                        child: AuthField(
                          controller: _email,
                          label: 'Email',
                          icon: Icons.mail_outline_rounded,
                          keyboardType: TextInputType.emailAddress,
                          action: TextInputAction.next,
                          validator: Validators.email,
                          autofillHints: const [AutofillHints.email],
                        ),
                      ),
                      const SizedBox(height: 14),
                      FadeSlideIn(
                        index: 5,
                        distance: 18,
                        child: AuthField(
                          controller: _password,
                          label: 'Password',
                          icon: Icons.lock_outline_rounded,
                          password: true,
                          action: TextInputAction.done,
                          onSubmitted: (_) => _submit(),
                          validator: (v) => (v ?? '').isEmpty ? 'Password is required' : null,
                          autofillHints: const [AutofillHints.password],
                        ),
                      ),
                      const SizedBox(height: 24),
                      FadeSlideIn(
                        index: 6,
                        distance: 18,
                        child: GradientButton(label: 'Sign in', loading: _loading, onPressed: _submit),
                      ),
                      const SizedBox(height: 18),
                      FadeSlideIn(
                        index: 7,
                        distance: 12,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('Don\'t have an account?',
                                style: TextStyle(color: AppColors.textSecondary)),
                            TextButton(onPressed: _openRegister, child: const Text('Sign up')),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}