import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';

class ReelVideoPlayer extends StatefulWidget {
  const ReelVideoPlayer({
    super.key,
    required this.videoUrl,
    this.thumbnailUrl,
    this.isActive = false,
    this.isMuted = false,
    this.onTogglePlay,
    this.onVisibilityChanged,
  });

  final String videoUrl;
  final String? thumbnailUrl;
  final bool isActive;
  final bool isMuted;
  final VoidCallback? onTogglePlay;
  final ValueChanged<bool>? onVisibilityChanged;

  @override
  State<ReelVideoPlayer> createState() => _ReelVideoPlayerState();
}

class _ReelVideoPlayerState extends State<ReelVideoPlayer> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void didUpdateWidget(covariant ReelVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      _disposeController();
      _init();
    } else {
      _applyState();
    }
  }

  Future<void> _init() async {
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
    await _controller!.initialize();
    _isInitialized = true;
    _applyState();
    if (mounted) setState(() {});
  }

  void _applyState() {
    if (_controller == null) return;
    _controller!.setVolume(widget.isMuted ? 0 : 1);
    if (widget.isActive) {
      _controller!.play();
      _isPlaying = true;
    } else {
      _controller!.pause();
      _isPlaying = false;
    }
  }

  Future<void> _togglePlay() async {
    if (_controller == null || !_isInitialized) return;
    if (_controller!.value.isPlaying) {
      await _controller!.pause();
      _isPlaying = false;
    } else {
      await _controller!.play();
      _isPlaying = true;
    }
    if (mounted) setState(() {});
    widget.onTogglePlay?.call();
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  void _disposeController() {
    _controller?.dispose();
    _controller = null;
  }

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
      key: ValueKey(widget.videoUrl),
      onVisibilityChanged: (info) {
        final visible = info.visibleFraction > 0.65;
        widget.onVisibilityChanged?.call(visible);
      },
      child: GestureDetector(
        onTap: _togglePlay,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (!_isInitialized && widget.thumbnailUrl != null)
              Image.network(widget.thumbnailUrl!, fit: BoxFit.cover),
            if (_isInitialized && _controller != null)
              FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _controller!.value.size.width,
                  height: _controller!.value.size.height,
                  child: VideoPlayer(_controller!),
                ),
              ),
            if (!_isPlaying)
              const Center(
                child: Icon(Icons.play_circle_outline,
                    size: 72, color: Colors.white70),
              ),
          ],
        ),
      ),
    );
  }
}
