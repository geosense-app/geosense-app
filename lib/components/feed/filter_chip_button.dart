import 'package:material_ui/material_ui.dart';
import 'package:geosense_korelasi/components/feed/feed_styles.dart';

class FilterChipButton extends StatelessWidget {
  const FilterChipButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? FeedColors.chipActive : FeedColors.chipInactive,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: FeedTextStyles.chip.copyWith(
            color: selected ? Colors.white : FeedColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
