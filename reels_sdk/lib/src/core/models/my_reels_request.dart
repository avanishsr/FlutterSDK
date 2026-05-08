class MyReelsRequest {
  const MyReelsRequest({
    this.ownerUserId,
    this.cursor,
    this.page = 1,
    this.limit = 20,
  });

  final String? ownerUserId;
  final String? cursor;
  final int page;
  final int limit;
}
