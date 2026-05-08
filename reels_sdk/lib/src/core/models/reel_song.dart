class ReelSong {
  const ReelSong({
    required this.id,
    required this.title,
    this.imageUrl,
    this.singerName,
    this.audioUrl,
    this.durationSeconds,
    this.isFavorite = false,
  });

  final String id;
  final String title;
  final String? imageUrl;
  final String? singerName;
  final String? audioUrl;
  final int? durationSeconds;
  final bool isFavorite;
}
