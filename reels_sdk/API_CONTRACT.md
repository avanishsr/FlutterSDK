# API Contract

## Public API surface

- `ReelsFeedScreen`
- `MyReelsScreen`
- `ReelsUploadScreen`
- `ReelsTheme`
- `ReelsSdkConfig`
- Contracts:
  - `AuthProvider`
  - `ReelMediaUploader`
  - `ReelsApiClient`
  - `AnalyticsProvider`
  - `NavigationHandler`
  - `SdkLogger`
- Models:
  - `ReelsFeedRequest`
  - `ReelsFeedResponse`
  - `MyReelsRequest`
  - `ReelModel`
  - `ReelUploadRequest`
  - `ReelUploadResult`
  - `ReelSong`
  - `EngagementState`
  - `PaginationCursor`
  - `ReelComment`
  - `ReelCommentsResponse`
  - `ApiError`

## Contract definitions

### AuthProvider
- `Future<String?> getAccessToken()`
- `Future<String?> refreshAccessToken()`
- `Future<void> onUnauthorized()`

### ReelsApiClient
- `fetchFeed(ReelsFeedRequest request)`
- `likeReel({reelId, isLike})`
- `shareReel({reelId})`
- `reportReel({reelId, reason})`
- `fetchComments({reelId, limit})`
- `createComment({reelId, text})`
- `uploadReel(ReelUploadRequest request)`
- `fetchMyReels(MyReelsRequest request)`
- `deleteMyReel({reelId})` (optional)
- `fetchSongs({query, favoritesOnly})` (optional)
- `toggleFavoriteSong(songId)` (optional)
- `bookmarkReel({reelId, isBookmarked})` (optional)

### ReelMediaUploader
- `uploadVideoFile(localVideoPath)`
- `uploadImageFile(localImagePath)`

### AnalyticsProvider
- `trackEvent(name, payload)`
- `setUserContext({userId, sessionId})` (optional)

### NavigationHandler
- `openProfile(userId)`
- `openComments(reelId)`
- `openShare(reelId)`

### SdkLogger
- `debug/info/warn/error`

## Request/response schemas

### ReelsFeedRequest
- `cursor` (optional, cursor pagination)
- `page` (optional, page compatibility)
- `limit`
- `seedReelId` (optional deep-link bootstrapping)

### ReelsFeedResponse
- `items: List<ReelModel>`
- `pagination: PaginationCursor`

### MyReelsRequest
- `ownerUserId` (optional; defaults to mapped auth user)
- `cursor` (optional)
- `page`
- `limit`

### ReelUploadRequest
- `videoUrl`
- `videoImageUrl`
- `videoTimeSeconds`
- `caption`
- `hashTagIds`
- `songId` (optional)
- `metadata` (optional)

### ReelUploadResult
- `reelId`
- `message` (optional)

### ReelSong
- `id`
- `title`
- `imageUrl`
- `singerName`
- `audioUrl`
- `durationSeconds`
- `isFavorite`

### PaginationCursor
- `nextCursor` (nullable)
- `page` (nullable)
- `pageSize` (nullable)
- `hasMore`

### ApiError
- `code`
- `message`
- `statusCode` (nullable)
- `details` (nullable)
- `isTransient`

## Default HTTP adapter endpoints

Current compatibility endpoints used by `HttpReelsApiClient`:
- `client/video/getAllVideos`
- `client/video/likeOrDislikeOfVideo`
- `client/video/shareCountOfVideo`
- `client/postOrvideoComment/getpostOrvideoComments`
- `client/postOrvideoComment/commentOfPostOrVideo`
- `client/report/reportByUser`
- `client/video/uploadvideo`
- `client/video/videosOfUser`
- `client/video/deleteParticularVideo`
- `client/song/getSongsByUser`
- `client/song/getFavoriteSongs`
- `client/song/searchSongs`
- `client/song/favoriteSongByUser`

Versioning is controlled by `ReelsSdkConfig.apiVersion` (`v1` by default).

## Events/callbacks

`ReelsFeedScreen`:
- `onReelChanged(ReelModel reel)`
- `onLikeChanged(ReelModel reel, bool isLike)`
