import 'package:flutter/foundation.dart';

import '../../core/contracts/analytics_provider.dart';
import '../../core/contracts/sdk_logger.dart';
import '../../core/models/reel_model.dart';
import '../../core/models/reels_feed_request.dart';
import '../../data/repositories/reels_repository.dart';
import '../../domain/usecases/fetch_reels_usecase.dart';

class ReelsFeedController extends ChangeNotifier {
  ReelsFeedController({
    required ReelsRepository repository,
    required AnalyticsProvider analytics,
    required SdkLogger logger,
    this.pageSize = 20,
  })  : _repository = repository,
        _analytics = analytics,
        _logger = logger,
        _fetchReelsUseCase = FetchReelsUseCase(repository);

  final ReelsRepository _repository;
  final FetchReelsUseCase _fetchReelsUseCase;
  final AnalyticsProvider _analytics;
  final SdkLogger _logger;
  final int pageSize;

  final List<ReelModel> _reels = [];
  List<ReelModel> get reels => List.unmodifiable(_reels);

  bool isInitialLoading = false;
  bool isPaginationLoading = false;
  String? errorMessage;
  String? _nextCursor;
  int _page = 1;
  bool _hasMore = true;

  Future<void> loadInitial({String? seedReelId}) async {
    isInitialLoading = true;
    errorMessage = null;
    _reels.clear();
    _page = 1;
    _nextCursor = null;
    _hasMore = true;
    notifyListeners();

    try {
      final response = await _fetchReelsUseCase(
        ReelsFeedRequest(
            page: _page,
            cursor: _nextCursor,
            limit: pageSize,
            seedReelId: seedReelId),
      );
      _reels.addAll(response.items);
      _nextCursor = response.pagination.nextCursor;
      _hasMore = response.pagination.hasMore;
    } catch (e, st) {
      errorMessage = 'Failed to load reels.';
      _logger.error('Initial feed load failed', error: e, stackTrace: st);
    } finally {
      isInitialLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (isPaginationLoading || !_hasMore) return;
    isPaginationLoading = true;
    notifyListeners();
    try {
      final response = await _fetchReelsUseCase(
        ReelsFeedRequest(
          page: _nextCursor == null ? ++_page : null,
          cursor: _nextCursor,
          limit: pageSize,
        ),
      );
      _reels.addAll(response.items);
      _nextCursor = response.pagination.nextCursor;
      _hasMore = response.pagination.hasMore;
    } catch (e, st) {
      _logger.warn('Pagination failed', error: e, stackTrace: st);
    } finally {
      isPaginationLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleLike(int index) async {
    if (index < 0 || index >= _reels.length) return;
    final reel = _reels[index];
    final wasLiked = reel.engagement.isLiked;
    final optimistic = reel.copyWith(
      engagement: reel.engagement.copyWith(
        isLiked: !wasLiked,
        likeCount: wasLiked
            ? reel.engagement.likeCount - 1
            : reel.engagement.likeCount + 1,
      ),
    );
    _reels[index] = optimistic;
    notifyListeners();

    try {
      await _repository.likeReel(reelId: reel.id, isLike: !wasLiked);
      await _analytics.trackEvent(
          'reel_like_toggled', {'reelId': reel.id, 'isLike': !wasLiked});
    } catch (e, st) {
      _reels[index] = reel;
      notifyListeners();
      _logger.warn('Like toggle failed; rollback applied',
          error: e, stackTrace: st);
    }
  }

  Future<void> shareReel(ReelModel reel) async {
    await _repository.shareReel(reel.id);
    await _analytics.trackEvent('reel_shared', {'reelId': reel.id});
  }

  Future<void> reportReel(ReelModel reel, String reason) async {
    await _repository.reportReel(reelId: reel.id, reason: reason);
    await _analytics
        .trackEvent('reel_reported', {'reelId': reel.id, 'reason': reason});
  }

  Future<void> createComment(
      {required String reelId, required String text}) async {
    await _repository.createComment(reelId: reelId, text: text);
    final index = _reels.indexWhere((r) => r.id == reelId);
    if (index >= 0) {
      final reel = _reels[index];
      _reels[index] = reel.copyWith(
        engagement: reel.engagement
            .copyWith(commentCount: reel.engagement.commentCount + 1),
      );
      notifyListeners();
    }
  }
}
