# Reels SDK

Reusable, adapter-driven Flutter SDK for building a full-screen vertical reels experience.

## What this SDK provides

- Full-screen reels feed (`ReelsFeedScreen`)
- Autoplay/pause by visibility
- Mute/unmute handling
- Pagination/infinite scroll
- Loading, empty, and error states
- Like with optimistic UI rollback
- Share/report hooks
- Full comments flow (fetch + create + sheet UI)
- Reel upload flow (`ReelsUploadScreen`, API contract + controller)
- Camera/gallery reel recording support with `ReelMediaUploader`
- My Reels listing flow (`MyReelsScreen`, pagination + delete hook)
- Adapter contracts for auth, API, analytics, navigation, and logging

## Requirements

- Flutter `>=3.19.0`
- Dart `>=3.3.0 <4.0.0`

## Installation

```yaml
dependencies:
  reels_sdk:
    path: ../reels_sdk
```

## 5-minute quick start

```dart
final config = ReelsSdkConfig(
  baseUrl: 'https://api.example.com',
  apiVersion: 'v1',
  apiKey: const String.fromEnvironment('REELS_API_KEY'),
  missingUserConfig: MissingUserConfig(
    enabled: true,
    createUserEndpoint: '/api/client/frs/create-user',
    errorStatusCodes: const [404],
    errorMessageContains: 'no user found',
    userContextProvider: () async => authStore.currentUser,
    frsUserIdCandidateKeys: const ['_id', 'id', 'userId'],
    nameCandidateKeys: const ['name', 'fullName'],
  ),
);

final screen = ReelsFeedScreen(
  apiClient: HttpReelsApiClient(
    config: config,
    authProvider: TokenAuthProvider(
      accessToken: () async => tokenStore.accessToken,
      refreshToken: () async => tokenStore.refresh(),
      onUnauthorized: () async => session.logout(),
    ),
    logger: const DebugSdkLogger(),
  ),
  navigationHandler: appNavigationHandler,
  analyticsProvider: const NoopAnalyticsProvider(),
  logger: const DebugSdkLogger(),
);
```

Upload and My Reels pages:

```dart
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => ReelsUploadScreen(
      apiClient: apiClient,
      mediaUploader: myMediaUploader, // enables camera/gallery + auto thumbnail
      analyticsProvider: const NoopAnalyticsProvider(),
      logger: const DebugSdkLogger(),
    ),
  ),
);

Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => MyReelsScreen(
      apiClient: apiClient,
      analyticsProvider: const NoopAnalyticsProvider(),
      logger: const DebugSdkLogger(),
    ),
  ),
);
```

## Configuration

- `baseUrl`: backend host (infra agnostic; DO, AWS, GCP, etc.)
- `apiVersion`: default `v1`; set empty string for legacy non-versioned endpoints
- `apiKey`: optional static key header
- `missingUserConfig`: optional auto user-provision flow
  - use when backend returns "user not found" for reels feed
  - SDK creates user by calling configured endpoint once
  - SDK retries `getAllVideos` immediately after successful create
- feature flags:
  - `enableComments`
  - `enableBookmarks`
  - `enableFollow`

## Required adapters

- `AuthProvider`
- `ReelsApiClient` (use `HttpReelsApiClient` or custom adapter)
- `NavigationHandler`
- `AnalyticsProvider` (noop allowed)
- `SdkLogger`

## Theming options

Use `ReelsTheme`:
- colors (`backgroundColor`, `foregroundColor`, `accentColor`)
- typography (`captionStyle`, `userNameStyle`, `metaStyle`)

## Event callbacks

`ReelsFeedScreen` supports:
- `onReelChanged`
- `onLikeChanged`

`ReelsUploadScreen` supports:
- `onUploadSuccess`

If `mediaUploader` is provided, the SDK can record from camera, pick from gallery,
generate thumbnail, upload media, and then create reel.
Without `mediaUploader`, it falls back to manual URL entry mode.

Hashtags can be entered as normal tags (for example `#fun, #music`); the default
HTTP adapter resolves/creates hashtag IDs before reel upload.

## Error handling

- API failures are surfaced with `ApiError`
- Unauthorized flow:
  1. SDK attempts `refreshAccessToken`
  2. If still unauthorized, calls `onUnauthorized`
- Like action uses optimistic update with rollback on failure

## Known limitations (v0.1.0)

- Bookmarks/follow exposed in contracts but not wired to UI controls yet
- Built-in comments sheet is minimal and meant to be replaceable
- Backend DTO mapping currently targets your existing `client/...` shape first
