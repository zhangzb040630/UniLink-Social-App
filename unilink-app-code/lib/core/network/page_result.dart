class PageResult<T> {
  final List<T> list;
  final int total;
  final int page;
  final int pageSize;

  const PageResult({
    required this.list,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  bool get hasMore => page * pageSize < total;

  factory PageResult.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) itemParser,
  ) {
    final raw = (json['list'] as List?) ?? const [];
    return PageResult<T>(
      list: raw
          .whereType<Map>()
          .map((e) => itemParser(Map<String, dynamic>.from(e)))
          .toList(),
      total: (json['total'] as num?)?.toInt() ?? 0,
      page: (json['page'] as num?)?.toInt() ?? 1,
      pageSize: (json['pageSize'] as num?)?.toInt() ?? 20,
    );
  }
}
