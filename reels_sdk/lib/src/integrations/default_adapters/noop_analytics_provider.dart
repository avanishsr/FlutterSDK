import '../../core/contracts/analytics_provider.dart';

class NoopAnalyticsProvider implements AnalyticsProvider {
  const NoopAnalyticsProvider();

  @override
  Future<void> setUserContext({String? userId, String? sessionId}) async {}

  @override
  Future<void> trackEvent(String name, Map<String, Object?> payload) async {}
}
