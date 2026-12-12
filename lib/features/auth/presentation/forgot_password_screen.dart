import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../application/auth_controller.dart';

/// Step 1 of the forgot-password flow, mirrors mk-frontend's "Forgot
/// password?" link on login.js - requests a 6-digit email OTP (see
/// mk-backend's POST /auth/request-password-reset), then hands off to
/// ResetPasswordScreen to enter it.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail});
  final String? initialEmail;

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  late final _emailController = TextEditingController(text: widget.initialEmail ?? '');
  bool _submitting = false;
  bool _requested = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_emailController.text.trim().isEmpty) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).requestPasswordReset(email: _emailController.text.trim());
      setState(() => _requested = true);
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
                  Text('Forgot password', textAlign: TextAlign.center, style: MkText.h3.copyWith(fontSize: 19, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    "Enter your email and we'll send you a reset code.",
                    textAlign: TextAlign.center,
                    style: MkText.bodySmall.copyWith(fontSize: 13, color: MkColors.darkGray),
                  ),
                  const SizedBox(height: 20),
                  Text('Email', style: MkText.caption.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700, color: MkColors.darkGray)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(hintText: 'you@example.com'),
                  ),
                  if (_requested) ...[
                    const SizedBox(height: 14),
                    Text(
                      '✓ If that email has an account, a code was sent.',
                      style: MkText.bodySmall.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600, color: MkColors.teal700),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () =>
                          context.push('${MkRoutes.resetPassword}?email=${Uri.encodeComponent(_emailController.text.trim())}'),
                      child: const Text('Enter code'),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: MkText.bodySmall.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600, color: MkColors.red)),
                  ],
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    child: Text(_submitting ? 'Sending…' : 'Send reset code'),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () => context.pop(),
                    child: const Text('Back to sign in'),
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
