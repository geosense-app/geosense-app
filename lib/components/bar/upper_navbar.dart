import 'package:material_ui/material_ui.dart';
import 'package:geosense_korelasi/navigation/alert_navigator.dart';
import 'package:geosense_korelasi/state/hazard_monitor.dart';
import 'package:geosense_korelasi/state/offline_mode.dart';
import 'package:geosense_korelasi/services/background_monitor.dart';

class UpperNavbar extends StatelessWidget implements PreferredSizeWidget {
  const UpperNavbar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 650;

    return AppBar(
      toolbarHeight: 64,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      centerTitle: false,
      titleSpacing: isCompact ? 12 : 24,

      title: Row(
        children: [
          // LOGO
          Container(
            width: 44,
            height: 44,
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F0F0),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFC4C4C4), width: 1.5),
            ),
            child: Image.asset(
              'assets/images/logo.png',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.explore_outlined,
                color: Color(0xFF0B4F73),
                size: 24,
              ),
            ),
          ),

          const SizedBox(width: 12),

          // BRAND INFORMATION
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  children: [
                    const Text(
                      'GEOSENSE',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Colors.black,
                        fontFamily: 'Inter',
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 1),

                const Text(
                  'MAGMA Indonesia - PVMBG',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF858585),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),

      // ACTION BUTTONS
      actions: [
        // GUARD ALERT: aktif hanya bila ada kejadian di sekitar pengguna
        ListenableBuilder(
          listenable: HazardMonitor.instance,
          builder: (context, _) {
            final active = HazardMonitor.instance.hasAlert;
            return SizedBox(
              height: 40,
              child: ElevatedButton(
                onPressed: active ? AlertNavigator.open : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8D1024),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFFE3E3E3),
                  disabledForegroundColor: const Color(0xFF9A9A9A),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  minimumSize: const Size(0, 40),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      active
                          ? Icons.notifications_active_rounded
                          : Icons.notifications_none_rounded,
                      size: 22,
                    ),
                    if (!isCompact) ...[
                      const SizedBox(width: 6),
                      const Text(
                        'Night Guard',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),

        const SizedBox(width: 8),

        // OFFLINE MODE: toggle aplikasi, bukan mematikan koneksi perangkat.
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: ListenableBuilder(
            listenable: OfflineMode.instance,
            builder: (context, _) {
              final offline = OfflineMode.instance.isOffline;
              final color = offline
                  ? const Color(0xFF8D1024)
                  : const Color(0xFFF0F0F0);
              final foreground = offline
                  ? Colors.white
                  : const Color(0xFF101010);

              return Tooltip(
                message: offline
                    ? 'Offline mode aktif • Radar terkunci di lokasi terakhir'
                    : 'Online mode • Ketuk untuk mengaktifkan Offline mode',
                child: Material(
                  color: color,
                  borderRadius: BorderRadius.circular(13),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(13),
                    onTap: () async {
                      final next = !OfflineMode.instance.isOffline;
                      await OfflineMode.instance.setOffline(next);

                      if (next) {
                        HazardMonitor.instance.stop();
                        await BackgroundMonitor.stop();
                      } else {
                        HazardMonitor.instance.start();
                        await BackgroundMonitor.start();
                        BackgroundMonitor.setUiForeground(true);
                      }

                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            next
                                ? 'Offline mode aktif. Data terakhir dipertahankan dan radar mengikuti lokasi terakhir.'
                                : 'Online mode aktif. Pemantauan bencana dilanjutkan.',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: Icon(
                        offline ? Icons.wifi_off_rounded : Icons.wifi_rounded,
                        size: 22,
                        color: foreground,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
