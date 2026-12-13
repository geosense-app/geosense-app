import 'package:material_ui/material_ui.dart';
import 'package:geosense_korelasi/components/feed/feed_styles.dart';
import 'package:geosense_korelasi/components/feed/feed_surface.dart';

/// Pesan di tengah (kosong / error) dalam kartu feed.
class FeedMessageCard extends StatelessWidget {
  const FeedMessageCard({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return FeedSurface(
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            const SizedBox(height: 8),
            Icon(icon, size: 32, color: FeedColors.textMuted),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: FeedTextStyles.body,
            ),
            if (onAction != null) ...[
              const SizedBox(height: 12),
              TextButton(onPressed: onAction, child: Text(actionLabel ?? 'Coba lagi')),
            ],
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}

/// Penutup daftar: spinner saat memuat halaman berikutnya, tombol ulangi saat gagal,
/// atau penanda "sudah semua".
class FeedListFooter extends StatelessWidget {
  const FeedListFooter({
    super.key,
    required this.loadingMore,
    required this.error,
    required this.hasMore,
    required this.onRetry,
  });

  final bool loadingMore;
  final String? error;
  final bool hasMore;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (loadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            Text(error!, textAlign: TextAlign.center, style: FeedTextStyles.body),
            TextButton(onPressed: onRetry, child: const Text('Muat lagi')),
          ],
        ),
      );
    }
    if (!hasMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text('Semua kejadian sudah ditampilkan', style: FeedTextStyles.mono()),
        ),
      );
    }
    return const SizedBox(height: 20);
  }
}
