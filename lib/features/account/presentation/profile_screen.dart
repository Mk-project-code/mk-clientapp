import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../../core/widgets/mk_screen_header.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/application/biometric_lock_controller.dart';

/// Mirrors mk-frontend's pages/account/settings.js — PATCH /account/profile
/// (name only; email is not editable, see UpdateProfileRequest) and
/// POST /account/change-password (same policy as sign-up, see account.py).
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  bool _nameInitialized = false;
  String? _passwordMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(authControllerProvider);
    final isLoading = userAsync.isLoading;

    if (userAsync.hasValue && userAsync.value != null && !_nameInitialized) {
      _nameController.text = userAsync.value!.name;
      _nameInitialized = true;
    }

    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            const MkScreenHeader(title: 'Profile & preferences'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _SectionCard(
                    title: 'Name',
                    children: [
                      TextField(controller: _nameController),
                      const SizedBox(height: 14),
                      ElevatedButton(
                        onPressed: isLoading
                            ? null
                            : () =>
                                ref.read(authControllerProvider.notifier).updateProfile(name: _nameController.text.trim()),
                        child: const Text('Save name'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _SectionCard(
                    title: 'Password',
                    children: [
                      Text('Current password', style: MkText.caption),
                      const SizedBox(height: 6),
                      TextField(controller: _currentPasswordController, obscureText: true),
                      const SizedBox(height: 12),
                      Text('New password', style: MkText.caption),
                      const SizedBox(height: 6),
                      TextField(controller: _newPasswordController, obscureText: true),
                      if (_passwordMessage != null) ...[
                        const SizedBox(height: 10),
                        Text(_passwordMessage!, style: MkText.bodySmall.copyWith(color: MkColors.teal)),
                      ],
                      const SizedBox(height: 14),
                      OutlinedButton(
                        onPressed: () async {
                          try {
                            await ref.read(authControllerProvider.notifier).changePassword(
                                  currentPassword: _currentPasswordController.text,
                                  newPassword: _newPasswordController.text,
                                );
                            setState(() => _passwordMessage = 'Password updated.');
                            _currentPasswordController.clear();
                            _newPasswordController.clear();
                          } catch (e) {
                            setState(() => _passwordMessage = e.toString());
                          }
                        },
                        child: const Text('Update password'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const _SectionCard(title: 'Security', children: [_BiometricLockToggle()]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A labeled white card wrapping one settings group (Name/Password/
/// Security) - same white-rounded-card convention used throughout the
/// app (product cards, fact cards, cart lines), so each group reads as
/// its own clearly separated block instead of one long flat form.
class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: MkText.h3),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _BiometricLockToggle extends ConsumerWidget {
  const _BiometricLockToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lockAsync = ref.watch(biometricLockControllerProvider);
    final controller = ref.read(biometricLockControllerProvider.notifier);
    final enabled = lockAsync.value ?? false;
    final label = ref.watch(biometricLabelProvider).value ?? 'device unlock';

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Require $label to open app', style: MkText.body),
              Text('Adds a lock screen each time you launch MontKailash.', style: MkText.caption),
            ],
          ),
        ),
        Switch(
          value: enabled,
          onChanged: lockAsync.isLoading
              ? null
              : (next) async {
                  if (next) {
                    final confirmed = await controller.enable();
                    if (!confirmed && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Couldn't verify $label on this device.")),
                      );
                    }
                  } else {
                    await controller.disable();
                  }
                },
        ),
      ],
    );
  }
}
