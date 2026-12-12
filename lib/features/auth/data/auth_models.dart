/// Mirrors mk-backend's UserPublic/UserAuthPublic (app/schemas.py).
class MkUser {
  const MkUser({required this.id, required this.name, required this.email, this.createdAt});

  final int id;
  final String name;
  final String email;
  final DateTime? createdAt;

  factory MkUser.fromJson(Map<String, dynamic> json) {
    return MkUser(
      id: json['id'] as int,
      name: json['name'] as String,
      email: json['email'] as String,
      createdAt: json['created_at'] == null ? null : DateTime.parse(json['created_at'] as String),
    );
  }
}

/// Response of POST /auth/signup and POST /auth/signin — the only two
/// endpoints that return a bearer token (see UserAuthPublic's docstring
/// in app/schemas.py: /auth/me deliberately does not).
class MkAuthResult {
  const MkAuthResult({required this.user, required this.accessToken});

  final MkUser user;
  final String accessToken;

  factory MkAuthResult.fromJson(Map<String, dynamic> json) {
    return MkAuthResult(user: MkUser.fromJson(json), accessToken: json['access_token'] as String);
  }
}

/// Mirrors mk-backend's InstoreTokenResponse — a short-lived, purpose-
/// scoped token (not the session token) encoded into the Rewards QR code.
class MkInstoreToken {
  const MkInstoreToken({required this.token, required this.expiresInSeconds});

  final String token;
  final int expiresInSeconds;

  factory MkInstoreToken.fromJson(Map<String, dynamic> json) => MkInstoreToken(
        token: json['token'] as String,
        expiresInSeconds: json['expires_in_seconds'] as int,
      );
}
