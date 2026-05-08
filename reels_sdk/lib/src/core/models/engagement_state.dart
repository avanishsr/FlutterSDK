class EngagementState {
  const EngagementState({
    required this.isLiked,
    required this.likeCount,
    required this.commentCount,
    this.shareCount = 0,
    this.isBookmarked = false,
  });

  final bool isLiked;
  final int likeCount;
  final int commentCount;
  final int shareCount;
  final bool isBookmarked;

  EngagementState copyWith({
    bool? isLiked,
    int? likeCount,
    int? commentCount,
    int? shareCount,
    bool? isBookmarked,
  }) {
    return EngagementState(
      isLiked: isLiked ?? this.isLiked,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      shareCount: shareCount ?? this.shareCount,
      isBookmarked: isBookmarked ?? this.isBookmarked,
    );
  }
}
