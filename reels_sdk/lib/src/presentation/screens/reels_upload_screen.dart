import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

import '../../core/contracts/analytics_provider.dart';
import '../../core/contracts/reel_media_uploader.dart';
import '../../core/contracts/reels_api_client.dart';
import '../../core/contracts/sdk_logger.dart';
import '../../core/models/reel_song.dart';
import '../../core/models/reel_upload_models.dart';
import '../../data/repositories/reels_repository.dart';
import '../controllers/reels_upload_controller.dart';

class ReelsUploadScreen extends StatefulWidget {
  const ReelsUploadScreen({
    super.key,
    required this.apiClient,
    required this.analyticsProvider,
    required this.logger,
    this.mediaUploader,
    this.onUploadSuccess,
  });

  final ReelsApiClient apiClient;
  final AnalyticsProvider analyticsProvider;
  final SdkLogger logger;
  final ReelMediaUploader? mediaUploader;
  final ValueChanged<ReelUploadResult>? onUploadSuccess;

  @override
  State<ReelsUploadScreen> createState() => _ReelsUploadScreenState();
}

class _ReelsUploadScreenState extends State<ReelsUploadScreen> {
  late final ReelsUploadController _controller;
  final _imagePicker = ImagePicker();
  VideoPlayerController? _videoController;
  String? _localVideoPath;
  String? _localThumbnailPath;
  int _videoDurationSeconds = 15;
  ReelSong? _selectedSong;
  bool _isLoadingSongs = false;
  List<ReelSong> _songs = const [];

  final _videoUrlController = TextEditingController();
  final _thumbnailController = TextEditingController();
  final _captionController = TextEditingController();
  final _hashtagsController = TextEditingController();
  final _videoTimeController = TextEditingController(text: '15');

  @override
  void initState() {
    super.initState();
    _controller = ReelsUploadController(
      repository: ReelsRepository(widget.apiClient),
      analytics: widget.analyticsProvider,
      logger: widget.logger,
    );
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _videoUrlController.dispose();
    _thumbnailController.dispose();
    _captionController.dispose();
    _hashtagsController.dispose();
    _videoTimeController.dispose();
    _controller.dispose();
    super.dispose();
  }

  bool get _usesLocalRecordingFlow => widget.mediaUploader != null;

  Future<void> _recordFromCamera() async {
    final file = await _imagePicker.pickVideo(source: ImageSource.camera);
    if (file == null) return;
    await _setSelectedVideo(file.path);
  }

  Future<void> _pickFromGallery() async {
    final file = await _imagePicker.pickVideo(source: ImageSource.gallery);
    if (file == null) return;
    await _setSelectedVideo(file.path);
  }

  Future<void> _setSelectedVideo(String path) async {
    _videoController?.dispose();
    _videoController = VideoPlayerController.file(File(path));
    await _videoController!.initialize();
    _videoDurationSeconds =
        _videoController!.value.duration.inSeconds.clamp(1, 1800);
    _localVideoPath = path;
    _localThumbnailPath = await VideoThumbnail.thumbnailFile(
      video: path,
      imageFormat: ImageFormat.JPEG,
      maxHeight: 720,
      quality: 85,
    );
    if (mounted) setState(() {});
  }

  Future<void> _openSongPicker() async {
    setState(() => _isLoadingSongs = true);
    try {
      _songs = await widget.apiClient.fetchSongs();
    } finally {
      if (mounted) setState(() => _isLoadingSongs = false);
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final searchController = TextEditingController();
        List<ReelSong> filtered = List.of(_songs);
        return StatefulBuilder(builder: (context, setSheetState) {
          Future<void> onSearch(String query) async {
            if (query.trim().isEmpty) {
              setSheetState(() => filtered = List.of(_songs));
              return;
            }
            final queried =
                await widget.apiClient.fetchSongs(query: query.trim());
            setSheetState(() => filtered = queried);
          }

          return SafeArea(
            child: SizedBox(
              height: 560,
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(height: 4, width: 34, color: Colors.black26),
                  const SizedBox(height: 12),
                  const Text('Add song',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: TextField(
                      controller: searchController,
                      onChanged: onSearch,
                      decoration: const InputDecoration(
                        hintText: 'Search songs',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? const Center(child: Text('No songs found'))
                        : ListView.builder(
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final song = filtered[index];
                              return ListTile(
                                leading: song.imageUrl == null
                                    ? const CircleAvatar(
                                        child: Icon(Icons.music_note))
                                    : CircleAvatar(
                                        backgroundImage:
                                            NetworkImage(song.imageUrl!)),
                                title: Text(song.title),
                                subtitle: Text(song.singerName ?? ''),
                                trailing: IconButton(
                                  icon: Icon(song.isFavorite
                                      ? Icons.favorite
                                      : Icons.favorite_border),
                                  onPressed: () async {
                                    await widget.apiClient
                                        .toggleFavoriteSong(song.id);
                                  },
                                ),
                                onTap: () {
                                  setState(() => _selectedSong = song);
                                  Navigator.pop(context);
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
  }

  Future<void> _submit() async {
    final messenger = ScaffoldMessenger.of(context);
    final caption = _captionController.text.trim();
    final tags = _hashtagsController.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    int seconds = int.tryParse(_videoTimeController.text.trim()) ?? 0;
    String videoUrl = _videoUrlController.text.trim();
    String imageUrl = _thumbnailController.text.trim();

    if (_usesLocalRecordingFlow) {
      if ((_localVideoPath ?? '').isEmpty) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Please record or pick a reel first')),
        );
        return;
      }
      if ((_localThumbnailPath ?? '').isEmpty) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Unable to generate reel thumbnail')),
        );
        return;
      }
      seconds = _videoDurationSeconds;
      final uploader = widget.mediaUploader!;
      videoUrl = await uploader.uploadVideoFile(_localVideoPath!);
      imageUrl = await uploader.uploadImageFile(_localThumbnailPath!);
    }

    if (videoUrl.isEmpty || imageUrl.isEmpty || seconds <= 0) {
      messenger.showSnackBar(
        const SnackBar(
            content:
                Text('Video URL, thumbnail URL, and duration are required')),
      );
      return;
    }

    final result = await _controller.upload(
      ReelUploadRequest(
        videoUrl: videoUrl,
        videoImageUrl: imageUrl,
        caption: caption,
        videoTimeSeconds: seconds,
        hashTagIds: tags,
        songId: _selectedSong?.id,
      ),
    );
    if (!mounted || result == null) return;
    widget.onUploadSuccess?.call(result);
    messenger.showSnackBar(
      SnackBar(content: Text(result.message ?? 'Reel uploaded')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Upload Reel')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_usesLocalRecordingFlow) ...[
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _recordFromCamera,
                        icon: const Icon(Icons.videocam),
                        label: const Text('Record Reel'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickFromGallery,
                        icon: const Icon(Icons.video_library),
                        label: const Text('Gallery'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_videoController != null &&
                    (_videoController!.value.isInitialized))
                  AspectRatio(
                    aspectRatio: _videoController!.value.aspectRatio,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        VideoPlayer(_videoController!),
                        IconButton(
                          onPressed: () {
                            if (_videoController!.value.isPlaying) {
                              _videoController!.pause();
                            } else {
                              _videoController!.play();
                            }
                            setState(() {});
                          },
                          icon: Icon(
                            _videoController!.value.isPlaying
                                ? Icons.pause_circle
                                : Icons.play_circle,
                            size: 44,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Selected song'),
                  subtitle: Text(_selectedSong == null
                      ? 'No song selected'
                      : '${_selectedSong!.title} • ${_selectedSong!.singerName ?? ''}'),
                  trailing: _isLoadingSongs
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : IconButton(
                          onPressed: _openSongPicker,
                          icon: const Icon(Icons.music_note),
                        ),
                ),
              ] else ...[
                TextField(
                  controller: _videoUrlController,
                  decoration: const InputDecoration(
                    labelText: 'Video URL',
                    hintText: 'https://...',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _thumbnailController,
                  decoration: const InputDecoration(
                    labelText: 'Thumbnail URL',
                    hintText: 'https://...',
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _captionController,
                decoration: const InputDecoration(labelText: 'Caption'),
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _hashtagsController,
                decoration: const InputDecoration(
                  labelText: 'Hashtags',
                  hintText: '#fun, #music, #reels',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _videoTimeController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'Video duration (seconds)'),
              ),
              if (_usesLocalRecordingFlow)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child:
                      Text('Duration auto-detected: $_videoDurationSeconds s'),
                ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _controller.isUploading ? null : _submit,
                child: _controller.isUploading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Upload Reel'),
              ),
              if (_controller.errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _controller.errorMessage!,
                  style: const TextStyle(color: Colors.red),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
