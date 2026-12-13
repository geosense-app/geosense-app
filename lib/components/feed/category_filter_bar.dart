import 'package:material_ui/material_ui.dart';
import 'package:geosense_korelasi/components/feed/filter_chip_button.dart';
import 'package:geosense_korelasi/models/feed_category.dart';

class CategoryFilterBar extends StatelessWidget {
  const CategoryFilterBar({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final FeedCategory selected;
  final ValueChanged<FeedCategory> onChanged;

  @override
  Widget build(BuildContext context) {
    final items = FeedCategory.values;
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: FilterChipButton(
              label: items[i].label,
              selected: items[i] == selected,
              onTap: () => onChanged(items[i]),
            ),
          ),
        ],
      ],
    );
  }
}
