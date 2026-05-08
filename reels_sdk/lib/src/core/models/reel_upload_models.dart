class ReelUploadRequest {
  const ReelUploadRequest({
    required this.videoUrl,
    required this.videoImageUrl,
    required this.videoTimeSeconds,
    this.caption = '',
    this.hashTagIds = const <String>[],
    this.songId,
    this.metadata = const <String, Object?>{},
  });

  final String videoUrl;
  final String videoImageUrl;
  final int videoTimeSeconds;
  final String caption;
  final List<String> hashTagIds;
  final String? songId;
  final Map<String, Object?> metadata;
}

class ReelUploadResult {
  const ReelUploadResult({
    required this.reelId,
    this.message,
  });

  final String reelId;
  final String? message;
}
