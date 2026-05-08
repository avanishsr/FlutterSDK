import '../../core/contracts/auth_provider.dart';

class TokenAuthProvider implements AuthProvider {
  TokenAuthProvider({
    required Future<String?> Function() accessToken,
    Future<String?> Function()? refreshToken,
    Future<void> Function()? onUnauthorized,
  })  : _accessToken = accessToken,
        _refreshToken = refreshToken,
        _onUnauthorized = onUnauthorized;

  final Future<String?> Function() _accessToken;
  final Future<String?> Function()? _refreshToken;
  final Future<void> Function()? _onUnauthorized;

  @override
  Future<String?> getAccessToken() => _accessToken();

  @override
  Future<void> onUnauthorized() async {
    await _onUnauthorized?.call();
  }

  @override
  Future<String?> refreshAccessToken() async {
    return _refreshToken?.call();
  }
}
