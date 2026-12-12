import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../application/auth_controller.dart';
import '../application/password_policy.dart';

/// Step 2 of the forgot-password flow, reached from ForgotPasswordScreen's
/// "Enter code" link - collects the 6-digit OTP email mk-backend sent
/// (POST /auth/request-password-reset) plus a new password, and calls
/// POST /auth/reset-password. Mirrors mk-frontend's reset-password.js.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key, this.initialEmail});
  final String? initialEmail;

  @override
  ConsumerState<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _emailController = TextEditingController(text: widget.initialEmail ?? '');
  final _otpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _submitting = false;
  bool _done = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_passwordController.text != _confirmController.text) {
      setState(() => _error = "Passwords don't match.");
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).resetPassword(
            email: _emailController.text.trim(),
            otp: _otpController.text.trim(),
            newPassword: _passwordController.text,
          );
      setState(() => _done = true);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child: SvgPicture.asset('assets/images/mk_logo.svg', height: 40)),
                  const SizedBox(height: 22),
                  if (_done) ...[
                    Text('Password reset', textAlign: TextAlign.center, style: MkText.h3.copyWith(fontSize: 19, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Text(
                      'Your password has been changed. Sign in with your new password.',
                      textAlign: TextAlign.center,
                      style: MkText.bodySmall.copyWith(fontSize: 13, color: MkColors.darkGray),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () => context.go(MkRoutes.signIn),
                      child: const Text('Sign in'),
                    ),
                  ] else
                    Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Enter your reset code', textAlign: TextAlign.center, style: MkText.h3.copyWith(fontSize: 19, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(
                            'Check your email for a 6-digit code - it expires in 10 minutes.',
                            textAlign: TextAlign.center,
                            style: MkText.bodySmall.copyWith(fontSize: 13, color: MkColors.darkGray),
                          ),
                          const SizedBox(height: 20),
                          Text('Email', style: MkText.caption.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700, color: MkColors.darkGray)),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(hintText: 'you@example.com'),
                            validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
                          ),
                          const SizedBox(height: 12),
                          Text('Reset code', style: MkText.caption.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700, color: MkColors.darkGray)),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _otpController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(hintText: '123456'),
                            validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter the code from your email' : null,
                          ),
                          const SizedBox(height: 12),
                          Text('New password', style: MkText.caption.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700, color: MkColors.darkGray)),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: true,
                            autofillHints: const [AutofillHints.newPassword],
                            decoration: const InputDecoration(hintText: 'Min. 8 characters'),
                            validator: (v) => passwordPolicyError(v ?? ''),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'At least 8 characters, with an uppercase letter, a lowercase letter, and a number.',
                            style: MkText.caption.copyWith(fontSize: 11.5, fontWeight: FontWeight.w400, color: MkColors.darkGray),
                          ),
                          const SizedBox(height: 12),
                          Text('Confirm new password', style: MkText.caption.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700, color: MkColors.darkGray)),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _confirmController,
                            obscureText: true,
                            decoration: const InputDecoration(hintText: 'Re-enter new password'),
                            validator: (v) => (v == null || v.isEmpty) ? 'Re-enter your new password' : null,
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            Text(_error!, style: MkText.bodySmall.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600, color: MkColors.red)),
                          ],
                          const SizedBox(height: 20),
                          ElevatedButton(
                            onPressed: _submitting ? null : _submit,
                            child: _submitting
                                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Text('Reset password'),
                          ),
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: () => context.go(MkRoutes.signIn),
                            child: const Text('Back to sign in'),
                          ),
                        ],
                      ),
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
