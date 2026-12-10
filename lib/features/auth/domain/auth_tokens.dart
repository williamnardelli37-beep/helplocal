/// Par de tokens devolvido por register, login e refresh.
class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.accessExpiresAt,
    required this.refreshToken,
    required this.refreshExpiresAt,
  });

  factory AuthTokens.fromJson(Map<String, dynamic> json) => AuthTokens(
        accessToken: json['access_token'] as String,
        accessExpiresAt: DateTime.parse(json['access_expires_at'] as String),
        refreshToken: json['refresh_token'] as String,
        refreshExpiresAt:
            DateTime.parse(json['refresh_expires_at'] as String),
      );

  final String accessToken;
  final DateTime accessExpiresAt;
  final String refreshToken;
  final DateTime refreshExpiresAt;

  Map<String, dynamic> toJson() => {
        'access_token': accessToken,
        'access_expires_at': accessExpiresAt.toIso8601String(),
        'refresh_token': refreshToken,
        'refresh_expires_at': refreshExpiresAt.toIso8601String(),
      };
}
