import 'package:material_ui/material_ui.dart';
import 'package:geosense_korelasi/components/feed/feed_styles.dart';

/// Chip tanggal. Jika [onTap] diisi, chip bisa diketuk (untuk membuka date picker).
class DateChip extends StatelessWidget {
  const DateChip({super.key, required this.date, this.onTap});

  final DateTime date;
  final VoidCallback? onTap;

  static const _bulan = [
    'JAN', 'FEB', 'MAR', 'APR', 'MEI', 'JUN',
    'JUL', 'AGU', 'SEP', 'OKT', 'NOV', 'DES',
  ];

  String get _text =>
      '${date.day.toString().padLeft(2, '0')} ${_bulan[date.month - 1]} ${date.year}';

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: FeedColors.dateChipBg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _text,
              style: FeedTextStyles.mono(
                color: FeedColors.dateChipText,
                weight: FontWeight.w700,
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 6),
              const Icon(
                Icons.calendar_month_rounded,
                size: 14,
                color: FeedColors.dateChipText,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
