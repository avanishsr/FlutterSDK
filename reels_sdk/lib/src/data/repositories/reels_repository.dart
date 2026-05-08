import '../../core/contracts/reels_api_client.dart';
import '../../core/models/comment_model.dart';
import '../../core/models/my_reels_request.dart';
import '../../core/models/reel_upload_models.dart';
import '../../core/models/reels_feed_request.dart';
import '../../core/models/reels_feed_response.dart';

class ReelsRepository {
  ReelsRepository(this._apiClient);

  final ReelsApiClient _apiClient;

  Future<ReelsFeedResponse> fetchFeed(ReelsFeedRequest request) =>
      _apiClient.fetchFeed(request);

  Future<void> likeReel({required String reelId, required bool isLike}) {
    return _apiClient.likeReel(reelId: reelId, isLike: isLike);
  }

  Future<void> shareReel(String reelId) => _apiClient.shareReel(reelId: reelId);

  Future<void> reportReel({required String reelId, required String reason}) {
    return _apiClient.reportReel(reelId: reelId, reason: reason);
  }

  Future<ReelCommentsResponse> fetchComments({required String reelId}) {
    return _apiClient.fetchComments(reelId: reelId);
  }

  Future<void> createComment({required String reelId, required String text}) {
    return _apiClient.createComment(reelId: reelId, text: text);
  }

  Future<ReelUploadResult> uploadReel(ReelUploadRequest request) {
    return _apiClient.uploadReel(request);
  }

  Future<ReelsFeedResponse> fetchMyReels(MyReelsRequest request) {
    return _apiClient.fetchMyReels(request);
  }

  Future<void> deleteMyReel({required String reelId}) {
    return _apiClient.deleteMyReel(reelId: reelId);
  }
}
