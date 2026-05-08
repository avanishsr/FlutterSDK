import '../../core/models/reels_feed_request.dart';
import '../../core/models/reels_feed_response.dart';
import '../../data/repositories/reels_repository.dart';

class FetchReelsUseCase {
  FetchReelsUseCase(this._repository);

  final ReelsRepository _repository;

  Future<ReelsFeedResponse> call(ReelsFeedRequest request) =>
      _repository.fetchFeed(request);
}
