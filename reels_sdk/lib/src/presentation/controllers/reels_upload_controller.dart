import 'package:flutter/foundation.dart';

import '../../core/contracts/analytics_provider.dart';
import '../../core/contracts/sdk_logger.dart';
import '../../core/models/reel_upload_models.dart';
import '../../data/repositories/reels_repository.dart';

class ReelsUploadController extends ChangeNotifier {
  ReelsUploadController({
    required ReelsRepository repository,
    required AnalyticsProvider analytics,
    required SdkLogger logger,
  })  : _repository = repository,
        _analytics = analytics,
        _logger = logger;

  final ReelsRepository _repository;
  final AnalyticsProvider _analytics;
  final SdkLogger _logger;

  bool isUploading = false;
  String? errorMessage;
  ReelUploadResult? lastResult;

  Future<ReelUploadResult?> upload(ReelUploadRequest request) async {
    if (isUploading) return null;
    isUploading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final result = await _repository.uploadReel(request);
      lastResult = result;
      await _analytics.trackEvent('reel_uploaded', {'reelId': result.reelId});
      return result;
    } catch (e, st) {
      errorMessage = 'Failed to upload reel.';
      _logger.error('Reel upload failed', error: e, stackTrace: st);
      return null;
    } finally {
      isUploading = false;
      notifyListeners();
    }
  }
}
