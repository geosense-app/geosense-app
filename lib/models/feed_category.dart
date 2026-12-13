enum FeedCategory {
  semua('Semua', 'semua'),
  gunung('Gunung', 'gunung'),
  gempa('Gempa', 'gempa'),
  longsor('Longsor', 'longsor');

  const FeedCategory(this.label, this.apiValue);
  final String label;

  /// Nilai query `category` untuk GET /geohazard/feed.
  final String apiValue;

  static FeedCategory fromApi(String? v) => FeedCategory.values.firstWhere(
        (c) => c.apiValue == v,
        orElse: () => FeedCategory.semua,
      );
}
