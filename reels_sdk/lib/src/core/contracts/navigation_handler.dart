abstract class NavigationHandler {
  Future<void> openProfile(String userId);

  Future<void> openComments(String reelId);

  Future<void> openShare(String reelId);
}
