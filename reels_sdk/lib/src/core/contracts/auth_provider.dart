/// Supplies auth state to SDK network adapters.
///
/// Expected behavior:
/// - [getAccessToken] returns a current bearer token or null when unavailable.
/// - [refreshAccessToken] attempts refresh and returns the new token or null.
/// - [onUnauthorized] is called after refresh attempts fail.
abstract class AuthProvider {
  Future<String?> getAccessToken();

  Future<String?> refreshAccessToken() async => null;

  Future<void> onUnauthorized();
}
