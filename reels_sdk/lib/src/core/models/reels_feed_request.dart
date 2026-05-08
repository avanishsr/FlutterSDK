import 'pagination_cursor.dart';

class ReelsFeedRequest {
  const ReelsFeedRequest({
    this.cursor,
    this.page,
    this.limit = 20,
    this.seedReelId,
    this.metadata = const {},
  });

  final String? cursor;
  final int? page;
  final int limit;
  final String? seedReelId;
  final Map<String, Object?> metadata;

  PaginationCursor toPaginationCursor({bool hasMore = true}) {
    return PaginationCursor(
      nextCursor: cursor,
      page: page,
      pageSize: limit,
      hasMore: hasMore,
    );
  }
}
