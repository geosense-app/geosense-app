import 'package:material_ui/material_ui.dart';
import 'package:geosense_korelasi/components/feed/feed_styles.dart';
import 'package:geosense_korelasi/components/feed/feed_surface.dart';
import 'package:geosense_korelasi/components/feed/level_badge.dart';
import 'package:geosense_korelasi/models/feed_item.dart';

class FeedCard extends StatelessWidget {
  const FeedCard({super.key, required this.item, this.onTap});

  final FeedItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: FeedSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                LevelBadge(label: item.badge),
                Text(item.time, style: FeedTextStyles.mono()),
              ],
            ),
            const SizedBox(height: 12),
            Text(item.title, style: FeedTextStyles.cardTitle),
            const SizedBox(height: 6),
            Text(item.description, style: FeedTextStyles.body),
          ],
        ),
      ),
    );
  }
}
