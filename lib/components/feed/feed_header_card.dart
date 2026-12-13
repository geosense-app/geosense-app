import 'package:material_ui/material_ui.dart';
import 'package:new_app/components/feed/category_filter_bar.dart';
import 'package:new_app/components/feed/date_chip.dart';
import 'package:new_app/components/feed/feed_styles.dart';
import 'package:new_app/components/feed/feed_surface.dart';
import 'package:new_app/models/feed_category.dart';

class FeedHeaderCard extends StatelessWidget {
  const FeedHeaderCard({
    super.key,
    required this.date,
    required this.selected,
    required this.onCategoryChanged,
    this.onDateTap,
  });

  final DateTime date;
  final FeedCategory selected;
  final ValueChanged<FeedCategory> onCategoryChanged;

  /// Dipanggil saat chip tanggal diketuk (membuka date picker).
  final VoidCallback? onDateTap;

  @override
  Widget build(BuildContext context) {
    return FeedSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MAGMA INDONESIA, PVMBG',
                      style: FeedTextStyles.mono(size: 10.5),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Peta & Feed Resmi Geologi',
                      style: FeedTextStyles.headerTitle,
                    ),
                  ],
                ),
              ),
              DateChip(date: date, onTap: onDateTap),
            ],
          ),
          const SizedBox(height: 14),
          CategoryFilterBar(selected: selected, onChanged: onCategoryChanged),
        ],
      ),
    );
  }
}
