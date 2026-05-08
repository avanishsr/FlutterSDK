## 0.1.0

- Initial reusable Flutter Reels SDK release.
- Added adapter contracts for auth, API, analytics, navigation, and logger.
- Added full-screen reels feed screen with vertical paging and autoplay/pause.
- Added optimistic like action, share/report hooks, and comments flow.
- Added default HTTP API client with token refresh + unauthorized hooks.
- Added integration docs, API contract docs, and runnable example app.
- Added reel upload support (`ReelUploadRequest`, `ReelsUploadScreen`, `uploadReel` API).
- Added My Reels support (`MyReelsRequest`, `MyReelsScreen`, `fetchMyReels`/`deleteMyReel` API).
- Added camera/gallery based reel creation flow in `ReelsUploadScreen`.
- Added optional song selection APIs (`fetchSongs`, `toggleFavoriteSong`) and `ReelSong` model.
- Added `ReelMediaUploader` contract for host-managed video/image uploads.
