class PaginationCursor {
  const PaginationCursor({
    this.nextCursor,
    this.page,
    this.pageSize,
    this.hasMore = true,
  });

  final String? nextCursor;
  final int? page;
  final int? pageSize;
  final bool hasMore;
}
