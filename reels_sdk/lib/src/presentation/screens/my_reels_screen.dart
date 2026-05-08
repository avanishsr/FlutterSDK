import 'package:flutter/material.dart';

import '../../core/contracts/analytics_provider.dart';
import '../../core/contracts/reels_api_client.dart';
import '../../core/contracts/sdk_logger.dart';
import '../../data/repositories/reels_repository.dart';
import '../controllers/my_reels_controller.dart';
import '../theme/reels_theme.dart';

class MyReelsScreen extends StatefulWidget {
  const MyReelsScreen({
    super.key,
    required this.apiClient,
    required this.analyticsProvider,
    required this.logger,
    this.ownerUserId,
    this.theme = const ReelsTheme(),
    this.onReelTap,
  });

  final ReelsApiClient apiClient;
  final AnalyticsProvider analyticsProvider;
  final SdkLogger logger;
  final String? ownerUserId;
  final ReelsTheme theme;
  final ValueChanged<String>? onReelTap;

  @override
  State<MyReelsScreen> createState() => _MyReelsScreenState();
}

class _MyReelsScreenState extends State<MyReelsScreen> {
  late final ScrollController _scrollController;
  late final MyReelsController _controller;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()
      ..addListener(() {
        if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 120) {
          _controller.loadMore();
        }
      });
    _controller = MyReelsController(
      repository: ReelsRepository(widget.apiClient),
      analytics: widget.analyticsProvider,
      logger: widget.logger,
      ownerUserId: widget.ownerUserId,
    )..loadInitial();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        if (_controller.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (_controller.errorMessage != null && _controller.items.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('My Reels')),
            body: Center(
              child: ElevatedButton(
                onPressed: _controller.loadInitial,
                child: const Text('Retry'),
              ),
            ),
          );
        }
        if (_controller.items.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('My Reels')),
            body: const Center(child: Text('No reels uploaded yet')),
          );
        }
        return Scaffold(
          appBar: AppBar(title: const Text('My Reels')),
          body: ListView.separated(
            controller: _scrollController,
            itemCount: _controller.items.length +
                (_controller.isPaginationLoading ? 1 : 0),
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              if (index >= _controller.items.length) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final reel = _controller.items[index];
              return ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: reel.thumbnailUrl == null
                      ? Container(
                          color: Colors.grey.shade300,
                          width: 58,
                          height: 72,
                          child: const Icon(Icons.video_library_outlined),
                        )
                      : Image.network(
                          reel.thumbnailUrl!,
                          width: 58,
                          height: 72,
                          fit: BoxFit.cover,
                        ),
                ),
                title: Text(reel.caption?.trim().isNotEmpty == true
                    ? reel.caption!
                    : 'Untitled reel'),
                subtitle: Text(
                  '${reel.engagement.likeCount} likes • ${reel.engagement.commentCount} comments',
                  style: widget.theme.metaStyle,
                ),
                onTap: () => widget.onReelTap?.call(reel.id),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'delete') {
                      _controller.deleteReel(reel.id);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}
