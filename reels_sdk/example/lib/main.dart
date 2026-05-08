import 'package:flutter/material.dart';
import 'package:reels_sdk/reels_sdk.dart';

void main() {
  runApp(const ExampleApp());
}

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    final apiClient = _MockApiClient();
    return MaterialApp(
      title: 'Reels SDK Example',
      theme: ThemeData.dark(),
      home: _ExampleHome(apiClient: apiClient),
    );
  }
}

class _ExampleHome extends StatelessWidget {
  const _ExampleHome({required this.apiClient});

  final ReelsApiClient apiClient;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reels SDK Example')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ReelsFeedScreen(
                    apiClient: apiClient,
                    navigationHandler: const NoopNavigationHandler(),
                    analyticsProvider: const NoopAnalyticsProvider(),
                    logger: const DebugSdkLogger(),
                  ),
                ),
              );
            },
            child: const Text('Open Reels Feed'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ReelsUploadScreen(
                    apiClient: apiClient,
                    mediaUploader: const _MockMediaUploader(),
                    analyticsProvider: const NoopAnalyticsProvider(),
                    logger: const DebugSdkLogger(),
                  ),
                ),
              );
            },
            child: const Text('Open Upload Reel'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MyReelsScreen(
                    apiClient: apiClient,
                    analyticsProvider: const NoopAnalyticsProvider(),
                    logger: const DebugSdkLogger(),
                  ),
                ),
              );
            },
            child: const Text('Open My Reels'),
          ),
        ],
      ),
    );
  }
}

class _MockApiClient implements ReelsApiClient {
  final List<ReelModel> _reels = List.generate(
    10,
    (index) => ReelModel(
      id: 'reel_$index',
      videoUrl:
          'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
      thumbnailUrl: 'https://picsum.photos/400/800?random=$index',
      caption: 'Sample reel #$index from SDK example',
      userId: 'user_$index',
      userName: 'creator$index',
      userDisplayName: 'Creator $index',
      engagement: const EngagementState(
        isLiked: false,
        likeCount: 100,
        commentCount: 10,
      ),
    ),
  );

  @override
  Future<void> createComment({
    required String reelId,
    required String text,
  }) async {}

  @override
  Future<ReelsFeedResponse> fetchFeed(ReelsFeedRequest request) async {
    final start = ((request.page ?? 1) - 1) * request.limit;
    final end = (start + request.limit).clamp(0, _reels.length);
    final data = _reels.sublist(start.clamp(0, _reels.length), end);
    return ReelsFeedResponse(
      items: data,
      pagination: PaginationCursor(
        page: (request.page ?? 1) + 1,
        pageSize: request.limit,
        hasMore: end < _reels.length,
      ),
    );
  }

  @override
  Future<ReelCommentsResponse> fetchComments({
    required String reelId,
    int limit = 50,
  }) async {
    return ReelCommentsResponse(
      comments: [
        ReelComment(
          id: 'c1',
          reelId: reelId,
          userId: 'u1',
          userName: 'alice',
          text: 'Nice reel!',
          createdAt: DateTime.now(),
        ),
      ],
      totalCount: 1,
    );
  }

  @override
  Future<void> likeReel({required String reelId, required bool isLike}) async {}

  @override
  Future<void> bookmarkReel({
    required String reelId,
    required bool isBookmarked,
  }) async {}

  @override
  Future<void> reportReel({
    required String reelId,
    required String reason,
  }) async {}

  @override
  Future<void> shareReel({required String reelId}) async {}

  @override
  Future<ReelsFeedResponse> fetchMyReels(MyReelsRequest request) async {
    final start = (request.page - 1) * request.limit;
    final end = (start + request.limit).clamp(0, _reels.length);
    final data = _reels.sublist(start.clamp(0, _reels.length), end);
    return ReelsFeedResponse(
      items: data,
      pagination: PaginationCursor(
        page: request.page + 1,
        pageSize: request.limit,
        hasMore: end < _reels.length,
      ),
    );
  }

  @override
  Future<ReelUploadResult> uploadReel(ReelUploadRequest request) async {
    final id = 'reel_${_reels.length + 1}';
    _reels.insert(
      0,
      ReelModel(
        id: id,
        videoUrl: request.videoUrl,
        thumbnailUrl: request.videoImageUrl,
        caption: request.caption,
        userId: 'me',
        userName: 'myself',
        userDisplayName: 'My Self',
        engagement: const EngagementState(
          isLiked: false,
          likeCount: 0,
          commentCount: 0,
        ),
      ),
    );
    return ReelUploadResult(reelId: id, message: 'Mock upload success');
  }

  @override
  Future<void> deleteMyReel({required String reelId}) async {
    _reels.removeWhere((item) => item.id == reelId);
  }

  @override
  Future<List<ReelSong>> fetchSongs({
    String query = '',
    bool favoritesOnly = false,
  }) async {
    final all = [
      const ReelSong(
        id: 's1',
        title: 'Summer Beat',
        singerName: 'Creator One',
        isFavorite: true,
      ),
      const ReelSong(id: 's2', title: 'Night Drive', singerName: 'Creator Two'),
    ];
    if (query.trim().isEmpty) return all;
    return all
        .where(
          (song) =>
              song.title.toLowerCase().contains(query.trim().toLowerCase()),
        )
        .toList();
  }

  @override
  Future<void> toggleFavoriteSong(String songId) async {}
}

class _MockMediaUploader implements ReelMediaUploader {
  const _MockMediaUploader();

  @override
  Future<String> uploadImageFile(String localImagePath) async {
    return 'file://$localImagePath';
  }

  @override
  Future<String> uploadVideoFile(String localVideoPath) async {
    return 'file://$localVideoPath';
  }
}
