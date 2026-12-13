import 'package:material_ui/material_ui.dart';
import 'package:geosense_korelasi/components/feed/feed_styles.dart';

class LevelBadge extends StatelessWidget {
  const LevelBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: FeedColors.badge,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label.toUpperCase(), style: FeedTextStyles.badge),
    );
  }
}
