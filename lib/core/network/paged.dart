/// Página de uma lista paginada por cursor (`{data, links:{next}, meta}`).
class Paged<T> {
  const Paged({required this.items, this.nextCursor});

  final List<T> items;

  /// Cursor da página seguinte (`null` = última).
  final String? nextCursor;

  bool get hasMore => nextCursor != null;

  Paged<T> append(Paged<T> next) =>
      Paged(items: [...items, ...next.items], nextCursor: next.nextCursor);
}

/// Extrai o cursor do `links.next` (`…?cursor=abc&per_page=20` → `abc`).
String? cursorFromLink(Object? link) {
  if (link is! String || link.isEmpty) return null;
  final uri = Uri.tryParse(link);
  final cursor = uri?.queryParameters['cursor'];
  return cursor == null || cursor.isEmpty ? null : cursor;
}

/// Faz parse do envelope paginado.
Paged<T> parsePage<T>(
  Map<String, dynamic> json,
  T Function(Map<String, dynamic>) fromJson,
) {
  final links = json['links'];
  return Paged(
    items: [
      for (final e in json['data'] as List)
        fromJson(e as Map<String, dynamic>),
    ],
    nextCursor:
        links is Map<String, dynamic> ? cursorFromLink(links['next']) : null,
  );
}

/// Lista não paginada no envelope `{data:[…]}`.
List<T> parseList<T>(
  Map<String, dynamic> json,
  T Function(Map<String, dynamic>) fromJson,
) =>
    [
      for (final e in json['data'] as List)
        fromJson(e as Map<String, dynamic>),
    ];
