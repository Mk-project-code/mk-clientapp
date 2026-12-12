import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../application/biometric_lock_controller.dart';

/// Shown when the signed-in customer has Face ID/Touch ID app-lock
/// enabled and hasn't unlocked yet this launch (see appRouterProvider's
/// redirect, which is the only thing that actually gates access past
/// this screen - same split as AgeGateScreen/AuthController). Same
/// compact centered-card-on-navy visual language as the age gate and
/// sign-in screens, since this is the same kind of "before you can use
/// the app" gate.
class AppLockScreen extends ConsumerStatefulWidget {
  const AppLockScreen({super.key});

  @override
  ConsumerState<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<AppLockScreen> {
  bool _attempting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Prompt immediately on arrival rather than waiting for a tap - this
    // screen only ever shows because the app is otherwise fully blocked,
    // so there's no reason to make the user tap twice to get the prompt
    // they're already here for.
    WidgetsBinding.instance.addPostFrameCallback((_) => _attemptUnlock());
  }

  Future<void> _attemptUnlock() async {
    setState(() {
      _attempting = true;
      _error = null;
    });
    try {
      final success = await runBiometricUnlock(ref);
      if (!success && mounted) setState(() => _error = "Couldn't verify Face ID. Try again.");
    } catch (_) {
      if (mounted) setState(() => _error = 'Face ID is unavailable right now.');
    } finally {
      if (mounted) setState(() => _attempting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = ref.watch(biometricLabelProvider).value ?? 'device unlock';
    final icon = label == 'Touch ID' ? Icons.fingerprint : Icons.face_outlined;

    return Scaffold(
      backgroundColor: MkColors.deepNavy,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 440),
              padding: const EdgeInsets.fromLTRB(36, 40, 36, 40),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SvgPicture.asset('assets/images/mk_logo.svg', height: 46),
                  const SizedBox(height: 24),
                  Icon(icon, size: 56, color: MkColors.teal),
                  const SizedBox(height: 16),
                  Text('Welcome back', style: MkText.h2, textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Text(
                    'Unlock with $label to continue to your account.',
                    style: MkText.body.copyWith(color: MkColors.darkGray),
                    textAlign: TextAlign.center,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: MkText.bodySmall.copyWith(color: MkColors.red), textAlign: TextAlign.center),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _attempting ? null : _attemptUnlock,
                      icon: _attempting
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Icon(icon),
                      label: Text(_attempting ? 'Verifying…' : 'Unlock with $label'),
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
