import 'package:material_ui/material_ui.dart';
import 'package:geosense_korelasi/components/feed/feed_styles.dart';
import 'package:geosense_korelasi/components/feed/wave_background.dart';

/// Kartu dasar halaman Feed: sudut membulat, border tipis, bayangan lembut.
class FeedSurface extends StatelessWidget {
  const FeedSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(22);
    return Container(
      decoration: BoxDecoration(
        color: FeedColors.surface,
        borderRadius: radius,
        border: Border.all(color: FeedColors.border),
        boxShadow: const [
          BoxShadow(
            color: FeedColors.shadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: WaveBackground(
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
