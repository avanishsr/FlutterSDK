# Integration Guide

## 1) Add dependency

```yaml
dependencies:
  reels_sdk:
    path: ../reels_sdk
```

## 2) Configure SDK

```dart
const config = ReelsSdkConfig(
  baseUrl: 'https://api.yourdomain.com',
  apiVersion: 'v1',
  apiKey: String.fromEnvironment('REELS_API_KEY'),
);
```

## 3) Wire auth

Provide token + refresh + unauthorized behavior:

```dart
final authProvider = TokenAuthProvider(
  accessToken: () async => authStore.accessToken,
  refreshToken: () async => authStore.refreshAccessToken(),
  onUnauthorized: () async => authStore.logout(),
);
```

## 4) Wire API

Use default HTTP adapter first:

```dart
final apiClient = HttpReelsApiClient(
  config: config,
  authProvider: authProvider,
  logger: const DebugSdkLogger(),
);
```

## 5) Wire analytics

Start with noop or implement your analytics SDK:

```dart
const analytics = NoopAnalyticsProvider();
```

## 6) Wire navigation

Implement `NavigationHandler` to open profile/comments/share in your app shell.

## 7) Render full-screen reels

```dart
ReelsFeedScreen(
  apiClient: apiClient,
  navigationHandler: appNavigationHandler,
  analyticsProvider: analytics,
  logger: const DebugSdkLogger(),
)
```

## 8) Troubleshooting

- **401 loops**: verify refresh hook returns a new token.
- **No reels visible**: check DTO keys (`_id`, `videoUrl`, `userName`, etc.) in API response.
- **Legacy endpoints**: set `apiVersion: ''`.
- **Share/profile behavior**: ensure `NavigationHandler` is implemented.

## 9) Add Upload Reel page

Use `ReelsUploadScreen` for a ready upload form:

```dart
ReelsUploadScreen(
  apiClient: apiClient,
  mediaUploader: mediaUploader, // enables camera recording + gallery pick flow
  analyticsProvider: analytics,
  logger: const DebugSdkLogger(),
  onUploadSuccess: (result) {
    // refresh parent tab or show success
  },
)
```

With `mediaUploader`, SDK handles:
- record reel from camera or pick from gallery
- auto thumbnail generation
- upload video/image via your uploader
- final reel create call with caption, hashtags, optional song ID

Without `mediaUploader`, screen stays in manual URL entry mode.

## 10) Add My Reels page

Use `MyReelsScreen`:

```dart
MyReelsScreen(
  apiClient: apiClient,
  analyticsProvider: analytics,
  logger: const DebugSdkLogger(),
  ownerUserId: currentUserId, // optional
)
```

Features:
- paginated list of user-owned reels
- tap callback (`onReelTap`) for custom navigation
- delete action with rollback on API failure
