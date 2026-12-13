import 'package:geosense_korelasi/models/feed_category.dart';

class FeedItem {
  const FeedItem({
    required this.id,
    required this.badge,
    required this.time,
    required this.title,
    required this.description,
    required this.category,
  });

  /// Unik lintas kategori, mis. "gempa:<uuid>". Dipakai untuk membuang duplikat.
  final String id;

  /// Contoh: "III-IV MMI", "LEVEL III (SIAGA)".
  final String badge;

  /// Contoh: "09:14 WIB".
  final String time;
  final String title;
  final String description;
  final FeedCategory category;

  static FeedItem? tryParse(Object? json) {
    if (json is! Map) return null;
    final id = json['id']?.toString() ?? '';
    final title = json['title']?.toString() ?? '';
    if (id.isEmpty || title.isEmpty) return null;
    return FeedItem(
      id: id,
      badge: json['badge']?.toString() ?? '',
      time: json['time']?.toString() ?? '',
      title: title,
      description: json['description']?.toString() ?? '',
      category: FeedCategory.fromApi(json['category']?.toString()),
    );
  }
}

/// Satu halaman hasil GET /geohazard/feed.
class FeedPage {
  const FeedPage({
    required this.items,
    required this.page,
    required this.hasMore,
    required this.unavailable,
  });

  final List<FeedItem> items;
  final int page;
  final bool hasMore;

  /// Sumber yang gagal dimuat server (kosong BUKAN berarti tidak ada kejadian).
  final List<String> unavailable;

  static FeedPage? tryParse(Object? body) {
    if (body is! Map) return null;
    final raw = body['data'];
    if (raw is! List) return null;
    return FeedPage(
      items: _parseItems(raw),
      page: (body['page'] as num?)?.toInt() ?? 1,
      hasMore: body['has_more'] == true,
      unavailable: [
        if (body['unavailable'] is List)
          for (final u in body['unavailable'] as List) u.toString(),
      ],
    );
  }

  static List<FeedItem> _parseItems(List raw) {
    final out = <FeedItem>[];
    for (final e in raw) {
      final item = FeedItem.tryParse(e);
      if (item != null) out.add(item);
    }
    return out;
  }
}
