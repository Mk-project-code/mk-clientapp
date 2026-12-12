import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../application/auth_controller.dart';
import '../application/password_policy.dart';
import 'google_sign_in_button.dart';

/// Matches pages/account/login.js's "signup" tab content exactly: a
/// Confirm password field, the real password-policy hint, and the 19+/
/// Terms disclaimer — none of which an earlier version of this screen had.
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordConfirmController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _passwordConfirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await ref.read(authControllerProvider.notifier).signUp(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
    final state = ref.read(authControllerProvider);
    if (state.hasValue && state.value != null && mounted) {
      context.go(MkRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final errorMessage = authErrorMessage(authState);
    final isLoading = authState.isLoading;

    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 400),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: MkColors.lightGray),
                boxShadow: [BoxShadow(color: MkColors.deepNavy.withValues(alpha: 0.07), blurRadius: 8, offset: const Offset(0, 2))],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: SvgPicture.asset('assets/images/mk_logo.svg', height: 40)),
                    const SizedBox(height: 22),
                    Text('Create your account', textAlign: TextAlign.center, style: MkText.h3.copyWith(fontSize: 19, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      'Get points on every order, price alerts, and one-tap reorders.',
                      textAlign: TextAlign.center,
                      style: MkText.bodySmall.copyWith(fontSize: 13, color: MkColors.darkGray),
                    ),
                    const SizedBox(height: 20),
                    const GoogleSignInButton(),
                    const SizedBox(height: 18),
                    Text('Full name', style: MkText.caption.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700, color: MkColors.darkGray)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _nameController,
                      autofillHints: const [AutofillHints.name],
                      decoration: const InputDecoration(hintText: 'Jordan Lee'),
                      validator: (value) => (value == null || value.trim().isEmpty) ? 'Enter your name' : null,
                    ),
                    const SizedBox(height: 12),
                    Text('Email', style: MkText.caption.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700, color: MkColors.darkGray)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(hintText: 'you@example.com'),
                      validator: (value) =>
                          (value == null || !value.contains('@')) ? 'Enter a valid email' : null,
                    ),
                    const SizedBox(height: 12),
                    Text('Password', style: MkText.caption.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700, color: MkColors.darkGray)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: true,
                      autofillHints: const [AutofillHints.newPassword],
                      decoration: const InputDecoration(hintText: 'Min. 8 characters'),
                      validator: (value) => passwordPolicyError(value ?? ''),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'At least 8 characters, with an uppercase letter, a lowercase letter, and a number.',
                      style: MkText.caption.copyWith(fontSize: 11.5, fontWeight: FontWeight.w400, color: MkColors.darkGray),
                    ),
                    const SizedBox(height: 12),
                    Text('Confirm password', style: MkText.caption.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700, color: MkColors.darkGray)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _passwordConfirmController,
                      obscureText: true,
                      decoration: const InputDecoration(hintText: 'Re-enter password'),
                      validator: (value) => value != _passwordController.text ? "Passwords don't match" : null,
                    ),
                    if (errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(errorMessage, style: MkText.bodySmall.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600, color: MkColors.red)),
                    ],
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: isLoading ? null : _submit,
                      child: isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Create account'),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'By creating an account you confirm you are 19+ and agree to our Terms and Privacy Policy.',
                      textAlign: TextAlign.center,
                      style: MkText.caption.copyWith(fontSize: 11.5, fontWeight: FontWeight.w400, color: MkColors.mutedGray),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => context.go(MkRoutes.signIn),
                      child: const Text('Already have an account? Sign in'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
