import 'package:flutter/material.dart';

import '../../core/contracts/analytics_provider.dart';
import '../../core/contracts/navigation_handler.dart';
import '../../core/contracts/reels_api_client.dart';
import '../../core/contracts/sdk_logger.dart';
import '../../core/models/reel_model.dart';
import '../../data/repositories/reels_repository.dart';
import '../controllers/reels_feed_controller.dart';
import '../theme/reels_theme.dart';
import '../widgets/reel_comments_sheet.dart';
import '../widgets/reel_video_player.dart';

class ReelsFeedScreen extends StatefulWidget {
  const ReelsFeedScreen({
    super.key,
    required this.apiClient,
    required this.navigationHandler,
    required this.analyticsProvider,
    required this.logger,
    this.theme = const ReelsTheme(),
    this.initialReelId,
    this.onReelChanged,
    this.onLikeChanged,
  });

  final ReelsApiClient apiClient;
  final NavigationHandler navigationHandler;
  final AnalyticsProvider analyticsProvider;
  final SdkLogger logger;
  final ReelsTheme theme;
  final String? initialReelId;
  final ValueChanged<ReelModel>? onReelChanged;
  final void Function(ReelModel reel, bool isLike)? onLikeChanged;

  @override
  State<ReelsFeedScreen> createState() => _ReelsFeedScreenState();
}

class _ReelsFeedScreenState extends State<ReelsFeedScreen> {
  late final PageController _pageController;
  late final ReelsFeedController _controller;
  bool _isMuted = false;
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _controller = ReelsFeedController(
      repository: ReelsRepository(widget.apiClient),
      analytics: widget.analyticsProvider,
      logger: widget.logger,
    )..loadInitial(seedReelId: widget.initialReelId);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        if (_controller.isInitialLoading) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (_controller.errorMessage != null && _controller.reels.isEmpty) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Unable to load reels'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                      onPressed: _controller.loadInitial,
                      child: const Text('Retry')),
                ],
              ),
            ),
          );
        }
        if (_controller.reels.isEmpty) {
          return const Scaffold(
              body: Center(child: Text('No reels available')));
        }

        return Scaffold(
          backgroundColor: widget.theme.backgroundColor,
          body: Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                scrollDirection: Axis.vertical,
                itemCount: _controller.reels.length,
                onPageChanged: (index) async {
                  setState(() => _activeIndex = index);
                  if (index >= _controller.reels.length - 2) {
                    await _controller.loadMore();
                  }
                  widget.onReelChanged?.call(_controller.reels[index]);
                },
                itemBuilder: (context, index) {
                  final reel = _controller.reels[index];
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      ReelVideoPlayer(
                        videoUrl: reel.videoUrl,
                        thumbnailUrl: reel.thumbnailUrl,
                        isActive: _activeIndex == index,
                        isMuted: _isMuted,
                      ),
                      _buildOverlay(context, reel, index),
                    ],
                  );
                },
              ),
              Positioned(
                top: MediaQuery.of(context).padding.top + 8,
                right: 12,
                child: IconButton(
                  onPressed: () => setState(() => _isMuted = !_isMuted),
                  icon: Icon(_isMuted ? Icons.volume_off : Icons.volume_up,
                      color: Colors.white),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOverlay(BuildContext context, ReelModel reel, int index) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: () =>
                        widget.navigationHandler.openProfile(reel.userId),
                    child: Text('@${reel.userName}',
                        style: widget.theme.userNameStyle),
                  ),
                  if ((reel.caption ?? '').isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child:
                          Text(reel.caption!, style: widget.theme.captionStyle),
                    ),
                ],
              ),
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  onPressed: () async {
                    final current = _controller.reels[index];
                    final nextValue = !current.engagement.isLiked;
                    await _controller.toggleLike(index);
                    widget.onLikeChanged?.call(current, nextValue);
                  },
                  icon: Icon(
                    reel.engagement.isLiked
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: reel.engagement.isLiked
                        ? widget.theme.accentColor
                        : widget.theme.foregroundColor,
                  ),
                ),
                Text('${reel.engagement.likeCount}',
                    style: widget.theme.metaStyle),
                IconButton(
                  onPressed: () => _openComments(reel),
                  icon: Icon(Icons.comment_outlined,
                      color: widget.theme.foregroundColor),
                ),
                Text('${reel.engagement.commentCount}',
                    style: widget.theme.metaStyle),
                IconButton(
                  onPressed: () async {
                    await _controller.shareReel(reel);
                    await widget.navigationHandler.openShare(reel.id);
                  },
                  icon: Icon(Icons.share_outlined,
                      color: widget.theme.foregroundColor),
                ),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert,
                      color: widget.theme.foregroundColor),
                  onSelected: (value) async {
                    if (value == 'report') {
                      await _controller.reportReel(reel, 'Inappropriate');
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'report', child: Text('Report'))
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openComments(ReelModel reel) async {
    await widget.navigationHandler.openComments(reel.id);
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => ReelCommentsSheet(
        commentsLoader: () => widget.apiClient.fetchComments(reelId: reel.id),
        onSendComment: (text) =>
            _controller.createComment(reelId: reel.id, text: text),
      ),
    );
  }
}
