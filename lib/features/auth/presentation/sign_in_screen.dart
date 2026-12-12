import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../application/auth_controller.dart';
import 'google_sign_in_button.dart';

/// Matches pages/account/login.js's "signin" tab content exactly (minus
/// the tab switcher itself — this app uses separate routes instead of an
/// in-page tab control) — real copy, real card layout, not the oversized
/// bare-text form an earlier version of this screen used.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await ref.read(authControllerProvider.notifier).signIn(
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
                    Text('Welcome back', textAlign: TextAlign.center, style: MkText.h3.copyWith(fontSize: 19, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      'Sign in to access your orders, rewards, and saved products.',
                      textAlign: TextAlign.center,
                      style: MkText.bodySmall.copyWith(fontSize: 13, color: MkColors.darkGray),
                    ),
                    const SizedBox(height: 20),
                    const GoogleSignInButton(),
                    const SizedBox(height: 18),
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
                      autofillHints: const [AutofillHints.password],
                      decoration: const InputDecoration(hintText: '••••••••'),
                      validator: (value) =>
                          (value == null || value.isEmpty) ? 'Enter your password' : null,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => context.push('${MkRoutes.forgotPassword}?email=${Uri.encodeComponent(_emailController.text.trim())}'),
                        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                        child: Text('Forgot password?', style: MkText.caption.copyWith(fontSize: 12, fontWeight: FontWeight.w700, color: MkColors.teal700)),
                      ),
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
                          : const Text('Sign in'),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () => context.go(MkRoutes.signUp),
                      child: const Text("Don't have an account? Sign up"),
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
