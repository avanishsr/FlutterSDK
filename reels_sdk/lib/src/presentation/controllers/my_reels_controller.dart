import 'package:flutter/foundation.dart';

import '../../core/contracts/analytics_provider.dart';
import '../../core/contracts/sdk_logger.dart';
import '../../core/models/my_reels_request.dart';
import '../../core/models/reel_model.dart';
import '../../data/repositories/reels_repository.dart';

class MyReelsController extends ChangeNotifier {
  MyReelsController({
    required ReelsRepository repository,
    required AnalyticsProvider analytics,
    required SdkLogger logger,
    this.pageSize = 20,
    this.ownerUserId,
  })  : _repository = repository,
        _analytics = analytics,
        _logger = logger;

  final ReelsRepository _repository;
  final AnalyticsProvider _analytics;
  final SdkLogger _logger;
  final int pageSize;
  final String? ownerUserId;

  final List<ReelModel> _items = [];
  List<ReelModel> get items => List.unmodifiable(_items);

  bool isLoading = false;
  bool isPaginationLoading = false;
  String? errorMessage;
  int _page = 1;
  bool _hasMore = true;

  Future<void> loadInitial() async {
    isLoading = true;
    errorMessage = null;
    _items.clear();
    _page = 1;
    _hasMore = true;
    notifyListeners();
    try {
      final response = await _repository.fetchMyReels(
        MyReelsRequest(ownerUserId: ownerUserId, page: _page, limit: pageSize),
      );
      _items.addAll(response.items);
      _hasMore = response.pagination.hasMore;
    } catch (e, st) {
      errorMessage = 'Failed to load your reels.';
      _logger.error('My reels load failed', error: e, stackTrace: st);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (isPaginationLoading || !_hasMore) return;
    isPaginationLoading = true;
    notifyListeners();
    try {
      final response = await _repository.fetchMyReels(
        MyReelsRequest(
          ownerUserId: ownerUserId,
          page: ++_page,
          limit: pageSize,
        ),
      );
      _items.addAll(response.items);
      _hasMore = response.pagination.hasMore;
    } catch (e, st) {
      _logger.warn('My reels pagination failed', error: e, stackTrace: st);
    } finally {
      isPaginationLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteReel(String reelId) async {
    final index = _items.indexWhere((item) => item.id == reelId);
    if (index < 0) return;
    final removed = _items.removeAt(index);
    notifyListeners();
    try {
      await _repository.deleteMyReel(reelId: reelId);
      await _analytics.trackEvent('my_reel_deleted', {'reelId': reelId});
    } catch (e, st) {
      _items.insert(index, removed);
      notifyListeners();
      _logger.warn('Delete my reel failed; rollback applied',
          error: e, stackTrace: st);
    }
  }
}
