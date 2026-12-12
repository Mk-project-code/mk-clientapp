/// Matches lib/utils.js's passwordPolicyError exactly - client-side only
/// (the backend re-validates independently), just here so a weak password
/// is rejected before a round trip instead of after. Shared by sign up
/// and reset-password, both of which need the exact same rule.
String? passwordPolicyError(String password) {
  if (password.length < 8) return 'Password must be at least 8 characters.';
  if (!RegExp(r'[a-z]').hasMatch(password)) return 'Password must include at least one lowercase letter.';
  if (!RegExp(r'[A-Z]').hasMatch(password)) return 'Password must include at least one uppercase letter.';
  if (!RegExp(r'[0-9]').hasMatch(password)) return 'Password must include at least one number.';
  return null;
}
