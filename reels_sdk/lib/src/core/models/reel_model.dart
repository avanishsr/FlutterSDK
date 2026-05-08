import 'engagement_state.dart';

class ReelModel {
  const ReelModel({
    required this.id,
    required this.videoUrl,
    required this.userId,
    required this.userName,
    required this.userDisplayName,
    required this.engagement,
    this.thumbnailUrl,
    this.caption,
    this.userAvatarUrl,
    this.isUserVerified = false,
  });

  final String id;
  final String videoUrl;
  final String? thumbnailUrl;
  final String? caption;
  final String userId;
  final String userName;
  final String userDisplayName;
  final String? userAvatarUrl;
  final bool isUserVerified;
  final EngagementState engagement;

  ReelModel copyWith({EngagementState? engagement}) {
    return ReelModel(
      id: id,
      videoUrl: videoUrl,
      thumbnailUrl: thumbnailUrl,
      caption: caption,
      userId: userId,
      userName: userName,
      userDisplayName: userDisplayName,
      userAvatarUrl: userAvatarUrl,
      isUserVerified: isUserVerified,
      engagement: engagement ?? this.engagement,
    );
  }
}
