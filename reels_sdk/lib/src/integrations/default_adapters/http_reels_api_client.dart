import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/reels_sdk_config.dart';
import '../../core/contracts/auth_provider.dart';
import '../../core/contracts/reels_api_client.dart';
import '../../core/contracts/sdk_logger.dart';
import '../../core/models/api_error.dart';
import '../../core/models/comment_model.dart';
import '../../core/models/my_reels_request.dart';
import '../../core/models/engagement_state.dart';
import '../../core/models/pagination_cursor.dart';
import '../../core/models/reel_model.dart';
import '../../core/models/reel_song.dart';
import '../../core/models/reel_upload_models.dart';
import '../../core/models/reels_feed_request.dart';
import '../../core/models/reels_feed_response.dart';

class HttpReelsApiClient implements ReelsApiClient {
  HttpReelsApiClient({
    required this.config,
    required this.authProvider,
    required this.logger,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final ReelsSdkConfig config;
  final AuthProvider authProvider;
  final SdkLogger logger;
  final http.Client _client;

  @override
  Future<ReelsFeedResponse> fetchFeed(ReelsFeedRequest request) async {
    final userId = await _getMappedUserId();
    logger.debug(
        'fetchFeed mappedUserId=$userId page=${request.page} limit=${request.limit}');
    final params = <String, String>{
      'limit': '${request.limit}',
      if (request.page != null) 'start': '${request.page}',
      if (request.cursor != null) 'cursor': request.cursor!,
      if (request.seedReelId != null) 'videoId': request.seedReelId!,
      if (userId != null && userId.isNotEmpty) 'userId': userId,
    };
    try {
      final firstAttempt =
          await _fetchFeedWithParams(request: request, queryParams: params);
      if (!_bodyIndicatesMissingUser(firstAttempt.body)) {
        return firstAttempt.response;
      }
      logger.debug('fetchFeed detected missing user in 2xx response body');
      final created = await _createMissingUser();
      if (!created) {
        logger
            .debug('fetchFeed could not create missing user from 2xx response');
        return firstAttempt.response;
      }
      final secondAttempt =
          await _fetchFeedWithParams(request: request, queryParams: params);
      return secondAttempt.response;
    } on ApiError catch (error) {
      logger.debug(
        'fetchFeed error status=${error.statusCode} details=${error.details}',
      );
      if (!_shouldCreateMissingUser(error)) rethrow;
      final created = await _createMissingUser();
      if (!created) rethrow;
      final retried =
          await _fetchFeedWithParams(request: request, queryParams: params);
      return retried.response;
    }
  }

  Future<_FeedFetchResult> _fetchFeedWithParams({
    required ReelsFeedRequest request,
    required Map<String, String> queryParams,
  }) async {
    final response = await _authorizedGet(
      'client/video/getAllVideos',
      queryParams: queryParams,
    );
    final body = _toMap(response.body);
    final data = body['data'];
    final itemsRaw = data is List ? data : const [];
    final items = itemsRaw
        .map((e) => _mapReel(Map<String, dynamic>.from(e as Map)))
        .toList();

    final nextCursor = body['nextCursor'] as String?;
    final hasMore = items.length >= request.limit;
    final feedResponse = ReelsFeedResponse(
      items: items,
      pagination: PaginationCursor(
        nextCursor: nextCursor,
        page: request.page == null ? null : request.page! + 1,
        pageSize: request.limit,
        hasMore: hasMore,
      ),
    );
    logger.debug('fetchFeed parsed items=${items.length} hasMore=$hasMore');
    return _FeedFetchResult(response: feedResponse, body: body);
  }

  @override
  Future<void> createComment(
      {required String reelId, required String text}) async {
    final userId = await _getMappedUserId();
    await _authorizedPost(
      'client/postOrvideoComment/commentOfPostOrVideo',
      queryParams: {
        'type': 'video',
        'videoId': reelId,
        'commentText': text,
        if (userId != null && userId.isNotEmpty) 'userId': userId,
      },
    );
  }

  @override
  Future<ReelCommentsResponse> fetchComments(
      {required String reelId, int limit = 50}) async {
    final userId = await _getMappedUserId();
    final response = await _authorizedGet(
      'client/postOrvideoComment/getpostOrvideoComments',
      queryParams: {
        'type': 'video',
        'videoId': reelId,
        'limit': '$limit',
        if (userId != null && userId.isNotEmpty) 'userId': userId,
      },
    );
    final body = _toMap(response.body);
    final commentsRaw =
        (body['postOrVideoComment'] ?? body['comments'] ?? []) as List;
    final comments = commentsRaw.map((e) {
      final map = Map<String, dynamic>.from(e as Map);
      return ReelComment(
        id: map['_id']?.toString() ?? '',
        reelId: reelId,
        userId: map['userId']?.toString() ?? '',
        userName: map['name']?.toString() ?? 'User',
        text: map['commentText']?.toString() ?? '',
        createdAt: DateTime.tryParse(map['createdAt']?.toString() ?? '') ??
            DateTime.now(),
        userAvatarUrl: map['userImage']?.toString(),
      );
    }).toList();

    return ReelCommentsResponse(
        comments: comments, totalCount: comments.length);
  }

  @override
  Future<void> likeReel({required String reelId, required bool isLike}) async {
    final userId = await _getMappedUserId();
    await _authorizedPost('client/video/likeOrDislikeOfVideo', queryParams: {
      'videoId': reelId,
      if (userId != null && userId.isNotEmpty) 'userId': userId,
    });
  }

  @override
  Future<void> reportReel(
      {required String reelId, required String reason}) async {
    final userId = await _getMappedUserId();
    await _authorizedPost(
      'client/report/reportByUser',
      queryParams: {
        'type': 'video',
        'videoId': reelId,
        'reportReason': reason,
        if (userId != null && userId.isNotEmpty) 'userId': userId,
      },
    );
  }

  @override
  Future<void> shareReel({required String reelId}) async {
    final userId = await _getMappedUserId();
    await _authorizedPost('client/video/shareCountOfVideo', queryParams: {
      'videoId': reelId,
      if (userId != null && userId.isNotEmpty) 'userId': userId,
    });
  }

  @override
  Future<void> bookmarkReel(
      {required String reelId, required bool isBookmarked}) async {}

  @override
  Future<ReelUploadResult> uploadReel(ReelUploadRequest request) async {
    final userId = await _getMappedUserId();
    final resolvedHashTagIds = await _resolveHashTagIds(request.hashTagIds);
    final body = <String, dynamic>{
      'caption': request.caption,
      'hashTagId': resolvedHashTagIds.join(','),
      'videoTime': request.videoTimeSeconds.toString(),
      'videoImage': request.videoImageUrl,
      'videoUrl': request.videoUrl,
      if ((request.songId ?? '').isNotEmpty) 'songId': request.songId,
      ...request.metadata,
    };

    final response = await _authorizedPost(
      'client/video/uploadvideo',
      queryParams: {
        if (userId != null && userId.isNotEmpty) 'userId': userId,
      },
      body: body,
    );
    final map = _toMap(response.body);
    final data = (map['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return ReelUploadResult(
      reelId: data['_id']?.toString() ?? '',
      message: map['message']?.toString(),
    );
  }

  Future<List<String>> _resolveHashTagIds(List<String> rawTokens) async {
    if (rawTokens.isEmpty) return const [];
    final Set<String> ids = <String>{};
    for (final token in rawTokens) {
      final trimmed = token.trim();
      if (trimmed.isEmpty) continue;
      if (_looksLikeMongoId(trimmed)) {
        ids.add(trimmed);
        continue;
      }
      final normalizedTag =
          trimmed.startsWith('#') ? trimmed.substring(1) : trimmed;
      if (normalizedTag.isEmpty) continue;

      final existingId = await _findHashTagId(normalizedTag);
      if (existingId != null && existingId.isNotEmpty) {
        ids.add(existingId);
        continue;
      }

      final createdId = await _createHashTag(normalizedTag);
      if (createdId != null && createdId.isNotEmpty) {
        ids.add(createdId);
      }
    }
    return ids.toList();
  }

  bool _looksLikeMongoId(String value) {
    final pattern = RegExp(r'^[a-fA-F0-9]{24}$');
    return pattern.hasMatch(value);
  }

  Future<String?> _findHashTagId(String hashTag) async {
    try {
      final response = await _authorizedGet(
        'client/hashTag/hashtagDrop',
        queryParams: {'hashTag': hashTag},
      );
      final map = _toMap(response.body);
      final data = (map['data'] as List?) ?? const [];
      for (final entry in data) {
        final row = Map<String, dynamic>.from(entry as Map);
        final title = row['hashTag']?.toString().toLowerCase().trim();
        if (title == hashTag.toLowerCase().trim()) {
          return row['_id']?.toString();
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<String?> _createHashTag(String hashTag) async {
    try {
      final response = await _authorizedPost(
        'client/hashTag/createHashTag',
        body: {'hashTag': hashTag},
      );
      final map = _toMap(response.body);
      final data = (map['data'] as Map?)?.cast<String, dynamic>() ?? const {};
      return data['_id']?.toString() ?? data['id']?.toString();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<ReelsFeedResponse> fetchMyReels(MyReelsRequest request) async {
    final mappedUserId = await _getMappedUserId();
    final ownerUserId = (request.ownerUserId?.isNotEmpty ?? false)
        ? request.ownerUserId
        : mappedUserId;
    final response = await _authorizedGet(
      'client/video/videosOfUser',
      queryParams: {
        if (ownerUserId != null && ownerUserId.isNotEmpty)
          'userId': ownerUserId,
        'start': '${request.page}',
        'limit': '${request.limit}',
      },
    );
    final body = _toMap(response.body);
    final list = (body['data'] as List?) ?? const [];
    final items =
        list.map((e) => _mapReel(Map<String, dynamic>.from(e as Map))).toList();
    return ReelsFeedResponse(
      items: items,
      pagination: PaginationCursor(
        nextCursor: body['nextCursor']?.toString(),
        page: request.page + 1,
        pageSize: request.limit,
        hasMore: items.length >= request.limit,
      ),
    );
  }

  @override
  Future<void> deleteMyReel({required String reelId}) async {
    final userId = await _getMappedUserId();
    await _authorizedPost(
      'client/video/deleteParticularVideo',
      queryParams: {
        'videoId': reelId,
        if (userId != null && userId.isNotEmpty) 'userId': userId,
      },
    );
  }

  @override
  Future<List<ReelSong>> fetchSongs({
    String query = '',
    bool favoritesOnly = false,
  }) async {
    final userId = await _getMappedUserId();
    final endpoint = query.trim().isNotEmpty
        ? 'client/song/searchSongs'
        : (favoritesOnly
            ? 'client/song/getFavoriteSongs'
            : 'client/song/getSongsByUser');

    final response = await _authorizedGet(
      endpoint,
      queryParams: {
        if (userId != null && userId.isNotEmpty) 'userId': userId,
        if (query.trim().isNotEmpty) 'search': query.trim(),
      },
    );
    final map = _toMap(response.body);
    final songsRaw = (map['songs'] ??
        map['data'] ??
        map['searchData'] ??
        map['favoriteSongs'] ??
        []) as List;
    return songsRaw.map((item) {
      final row = Map<String, dynamic>.from(item as Map);
      final songData = row['songId'] is Map
          ? Map<String, dynamic>.from(row['songId'] as Map)
          : row;
      return ReelSong(
        id: songData['_id']?.toString() ?? songData['id']?.toString() ?? '',
        title: songData['songTitle']?.toString() ??
            songData['title']?.toString() ??
            'Song',
        imageUrl: songData['songImage']?.toString(),
        singerName: songData['singerName']?.toString(),
        audioUrl: songData['songLink']?.toString(),
        durationSeconds: (songData['songTime'] as num?)?.toInt(),
        isFavorite: row['isFavorite'] == true || favoritesOnly,
      );
    }).toList();
  }

  @override
  Future<void> toggleFavoriteSong(String songId) async {
    final userId = await _getMappedUserId();
    await _authorizedPost(
      'client/song/favoriteSongByUser',
      queryParams: {
        'soundId': songId,
        if (userId != null && userId.isNotEmpty) 'userId': userId,
      },
    );
  }

  Future<http.Response> _authorizedGet(
    String endpoint, {
    Map<String, String> queryParams = const {},
    bool includeApiVersion = true,
  }) async {
    return _authorizedRequest(
      'GET',
      endpoint,
      queryParams: queryParams,
      includeApiVersion: includeApiVersion,
    );
  }

  Future<http.Response> _authorizedPost(
    String endpoint, {
    Map<String, String> queryParams = const {},
    Map<String, dynamic>? body,
    bool includeApiVersion = true,
  }) async {
    return _authorizedRequest(
      'POST',
      endpoint,
      queryParams: queryParams,
      body: body,
      includeApiVersion: includeApiVersion,
    );
  }

  Future<http.Response> _authorizedRequest(
    String method,
    String endpoint, {
    Map<String, String> queryParams = const {},
    Map<String, dynamic>? body,
    bool includeApiVersion = true,
  }) async {
    Future<http.Response> doRequest(String? token) async {
      final headers = <String, String>{
        'Content-Type': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
        if ((config.apiKey ?? '').isNotEmpty) 'key': config.apiKey!,
      };
      final url = Uri.parse(
        config.buildPath(endpoint, includeApiVersion: includeApiVersion),
      ).replace(queryParameters: queryParams);
      logger.debug('HTTP $method $url');
      if (method == 'GET') {
        return _client.get(url, headers: headers).timeout(config.readTimeout);
      }
      return _client
          .post(url,
              headers: headers, body: body == null ? null : jsonEncode(body))
          .timeout(config.readTimeout);
    }

    final token = await authProvider.getAccessToken();
    var response = await doRequest(token);
    if (response.statusCode == 401) {
      final refreshed = await authProvider.refreshAccessToken();
      if (refreshed != null && refreshed.isNotEmpty) {
        response = await doRequest(refreshed);
      } else {
        await authProvider.onUnauthorized();
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiError(
        code: 'http_${response.statusCode}',
        message: 'API request failed',
        statusCode: response.statusCode,
        details: response.body,
        isTransient: response.statusCode >= 500,
      );
    }
    return response;
  }

  bool _shouldCreateMissingUser(ApiError error) {
    final rule = config.missingUserConfig;
    if (!rule.enabled || rule.userContextProvider == null) {
      logger.debug('missing-user flow disabled or userContextProvider missing');
      return false;
    }
    final statusMatches = error.statusCode != null &&
        rule.errorStatusCodes.contains(error.statusCode);
    final message = '${error.details ?? error.message}'.toLowerCase();
    final textMatches = _matchesMissingUserText(message);
    logger.debug(
      'missing-user error match statusMatches=$statusMatches textMatches=$textMatches',
    );
    return statusMatches || textMatches;
  }

  bool _bodyIndicatesMissingUser(Map<String, dynamic> body) {
    final rule = config.missingUserConfig;
    if (!rule.enabled || rule.userContextProvider == null) return false;
    final asText = jsonEncode(body).toLowerCase();
    final match = _matchesMissingUserText(asText);
    logger.debug('missing-user body match=$match');
    return match;
  }

  bool _matchesMissingUserText(String text) {
    final ruleToken =
        config.missingUserConfig.errorMessageContains.toLowerCase().trim();
    final fallbackTokens = <String>{
      'user does not found',
      'user not found',
      'no user found',
      'user does not exist',
      'user doesn\'t exist',
    };
    if (ruleToken.isNotEmpty) {
      fallbackTokens.add(ruleToken);
    }
    for (final token in fallbackTokens) {
      if (text.contains(token)) return true;
    }
    return false;
  }

  Future<bool> _createMissingUser() async {
    final rule = config.missingUserConfig;
    final provider = rule.userContextProvider;
    if (provider == null) return false;

    final user = await provider();
    if (user == null || user.isEmpty) {
      logger.debug('Missing user bootstrap skipped: user context unavailable');
      return false;
    }

    final frsUserId = _firstNonEmptyValue(user, rule.frsUserIdCandidateKeys);
    final resolvedName =
        _firstNonEmptyValue(user, rule.nameCandidateKeys) ?? 'User';
    logger.debug(
      'Missing user bootstrap resolved frsUserId=$frsUserId name=$resolvedName endpoint=${rule.createUserEndpoint}',
    );
    if (frsUserId == null) {
      logger.debug(
          'Missing user bootstrap skipped: frsUserId missing in user context');
      return false;
    }

    await _authorizedPost(
      rule.createUserEndpoint,
      body: {
        'frsUserId': frsUserId,
        'name': resolvedName,
        'userName': rule.userName,
        'image': rule.image,
        'email': rule.email,
      },
      includeApiVersion: false,
    );
    logger.debug('Missing user bootstrap succeeded for reels user');
    return true;
  }

  String? _firstNonEmptyValue(
    Map<String, dynamic> source,
    List<String> candidateKeys,
  ) {
    for (final key in candidateKeys) {
      final value = source[key]?.toString().trim();
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  Future<String?> _getMappedUserId() async {
    final provider = config.missingUserConfig.userContextProvider;
    if (provider == null) {
      logger.debug('mappedUserId unavailable: userContextProvider not set');
      return null;
    }
    final user = await provider();
    if (user == null || user.isEmpty) {
      logger.debug('mappedUserId unavailable: user context is empty');
      return null;
    }
    return _firstNonEmptyValue(
      user,
      config.missingUserConfig.frsUserIdCandidateKeys,
    );
  }

  Map<String, dynamic> _toMap(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiError(
          code: 'invalid_response', message: 'Expected a JSON object');
    }
    return decoded;
  }

  ReelModel _mapReel(Map<String, dynamic> map) {
    return ReelModel(
      id: map['_id']?.toString() ?? '',
      videoUrl: map['videoUrl']?.toString() ?? '',
      thumbnailUrl: map['videoImage']?.toString(),
      caption: map['caption']?.toString(),
      userId: map['userId']?.toString() ?? '',
      userName: map['userName']?.toString() ?? '',
      userDisplayName: map['name']?.toString() ?? '',
      userAvatarUrl: map['userImage']?.toString(),
      isUserVerified: map['isVerified'] == true,
      engagement: EngagementState(
        isLiked: map['isLike'] == true,
        likeCount: (map['totalLikes'] as num?)?.toInt() ?? 0,
        commentCount: (map['totalComments'] as num?)?.toInt() ?? 0,
        shareCount: (map['shareCount'] as num?)?.toInt() ?? 0,
      ),
    );
  }
}

class _FeedFetchResult {
  const _FeedFetchResult({
    required this.response,
    required this.body,
  });

  final ReelsFeedResponse response;
  final Map<String, dynamic> body;
}
