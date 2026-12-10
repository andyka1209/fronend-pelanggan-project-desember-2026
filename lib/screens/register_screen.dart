import 'package:flutter/services.dart' show AutofillHints;
import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../utils/format.dart';
import '../widgets/app_widgets.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/motion.dart';

// Pop dengan email baru supaya LoginScreen bisa mengisinya otomatis.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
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
      await AuthService.register(
        name: _name.text,
        email: _email.text,
        phone: _phone.text,
        password: _password.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(_email.text.trim());
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.displayMessage);
    } finally {
      if (mounted) setState(() => _loading = false);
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
              height: 250,
              child: SafeArea(
                bottom: false,
                child: Stack(
                  children: [
                    Align(
                      alignment: Alignment.topLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 16, top: 8),
                        child: Pressable(
                          scale: 0.9,
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 36),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Hero(tag: 'brand-logo', child: BrandLogo(size: 56)),
                            const SizedBox(height: 12),
                            const FadeSlideIn(
                              distance: 12,
                              child: Text('Create account',
                                  style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800, color: Colors.white)),
                            ),
                            const SizedBox(height: 4),
                            FadeSlideIn(
                              index: 1,
                              distance: 12,
                              child: Text('Create an account to start booking.',
                                  style: TextStyle(fontSize: 13.5, color: Colors.white.withValues(alpha: 0.85))),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AuthError(_error),
                      FadeSlideIn(
                        index: 2,
                        distance: 18,
                        child: AuthField(
                          controller: _name,
                          label: 'Full name',
                          icon: Icons.person_outline_rounded,
                          action: TextInputAction.next,
                          validator: Validators.name,
                          autofillHints: const [AutofillHints.name],
                        ),
                      ),
                      const SizedBox(height: 14),
                      FadeSlideIn(
                        index: 3,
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
                        index: 4,
                        distance: 18,
                        child: AuthField(
                          controller: _phone,
                          label: 'Phone number',
                          icon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          action: TextInputAction.next,
                          validator: Validators.phone,
                          autofillHints: const [AutofillHints.telephoneNumber],
                        ),
                      ),
                      const SizedBox(height: 14),
                      FadeSlideIn(
                        index: 5,
                        distance: 18,
                        child: AuthField(
                          controller: _password,
                          label: 'Password (min. 8 characters)',
                          icon: Icons.lock_outline_rounded,
                          password: true,
                          action: TextInputAction.next,
                          validator: Validators.password,
                          autofillHints: const [AutofillHints.newPassword],
                        ),
                      ),
                      const SizedBox(height: 14),
                      FadeSlideIn(
                        index: 6,
                        distance: 18,
                        child: AuthField(
                          controller: _confirm,
                          label: 'Repeat password',
                          icon: Icons.lock_reset_rounded,
                          password: true,
                          action: TextInputAction.done,
                          onSubmitted: (_) => _submit(),
                          validator: (v) => v == _password.text ? null : 'Passwords do not match',
                        ),
                      ),
                      const SizedBox(height: 24),
                      FadeSlideIn(
                        index: 7,
                        distance: 18,
                        child: GradientButton(label: 'Sign up', loading: _loading, onPressed: _submit),
                      ),
                      const SizedBox(height: 14),
                      FadeSlideIn(
                        index: 8,
                        distance: 12,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('Already have an account?',
                                style: TextStyle(color: AppColors.textSecondary)),
                            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Sign in')),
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