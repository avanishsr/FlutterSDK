class ReelComment {
  const ReelComment({
    required this.id,
    required this.reelId,
    required this.userId,
    required this.userName,
    required this.text,
    required this.createdAt,
    this.userAvatarUrl,
  });

  final String id;
  final String reelId;
  final String userId;
  final String userName;
  final String text;
  final DateTime createdAt;
  final String? userAvatarUrl;
}

class ReelCommentsResponse {
  const ReelCommentsResponse({
    required this.comments,
    required this.totalCount,
  });

  final List<ReelComment> comments;
  final int totalCount;
}
