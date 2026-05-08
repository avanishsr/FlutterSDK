import '../../core/contracts/navigation_handler.dart';

class NoopNavigationHandler implements NavigationHandler {
  const NoopNavigationHandler();

  @override
  Future<void> openComments(String reelId) async {}

  @override
  Future<void> openProfile(String userId) async {}

  @override
  Future<void> openShare(String reelId) async {}
}
