import '../models/comment_model.dart';
import '../models/my_reels_request.dart';
import '../models/reel_song.dart';
import '../models/reel_upload_models.dart';
import '../models/reels_feed_request.dart';
import '../models/reels_feed_response.dart';

abstract class ReelsApiClient {
  Future<ReelsFeedResponse> fetchFeed(ReelsFeedRequest request);

  Future<void> likeReel({required String reelId, required bool isLike});

  Future<void> shareReel({required String reelId});

  Future<void> reportReel({
    required String reelId,
    required String reason,
  });

  Future<ReelCommentsResponse> fetchComments({
    required String reelId,
    int limit = 50,
  });

  Future<void> createComment({
    required String reelId,
    required String text,
  });

  Future<ReelUploadResult> uploadReel(ReelUploadRequest request);

  Future<ReelsFeedResponse> fetchMyReels(MyReelsRequest request);

  Future<void> deleteMyReel({required String reelId}) async {}

  Future<List<ReelSong>> fetchSongs({
    String query = '',
    bool favoritesOnly = false,
  }) async =>
      const [];

  Future<void> toggleFavoriteSong(String songId) async {}

  Future<void> bookmarkReel(
      {required String reelId, required bool isBookmarked}) async {}
}
