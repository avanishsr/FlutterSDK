import 'pagination_cursor.dart';
import 'reel_model.dart';

class ReelsFeedResponse {
  const ReelsFeedResponse({
    required this.items,
    required this.pagination,
  });

  final List<ReelModel> items;
  final PaginationCursor pagination;
}
