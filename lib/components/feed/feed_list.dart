import 'package:material_ui/material_ui.dart';
import 'package:geosense_korelasi/components/feed/feed_card.dart';
import 'package:geosense_korelasi/models/feed_item.dart';

/// Daftar kartu feed sebagai sliver (dipakai di dalam CustomScrollView
/// supaya infinite scroll tetap lazy dan header ikut ter-scroll).
class SliverFeedList extends StatelessWidget {
  const SliverFeedList({super.key, required this.items});

  final List<FeedItem> items;

  @override
  Widget build(BuildContext context) {
    // Item & pemisah selang-seling (kompatibel dengan Flutter lama, tanpa SliverList.separated).
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) => index.isOdd
            ? const SizedBox(height: 14)
            : FeedCard(item: items[index ~/ 2]),
        childCount: items.isEmpty ? 0 : items.length * 2 - 1,
      ),
    );
  }
}
