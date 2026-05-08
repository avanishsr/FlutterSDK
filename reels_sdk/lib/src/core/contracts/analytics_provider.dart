abstract class AnalyticsProvider {
  Future<void> setUserContext({String? userId, String? sessionId}) async {}

  Future<void> trackEvent(String name, Map<String, Object?> payload);
}
