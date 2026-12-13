import 'package:material_ui/material_ui.dart';
import 'package:geosense_korelasi/components/radar/interactive_safety_map.dart';
import 'package:geosense_korelasi/components/radar/quake_zone_overlay.dart';
import 'package:geosense_korelasi/models/hazard_guidance.dart';
import 'package:geosense_korelasi/state/hazard_monitor.dart';

/// Kartu peta + "Respons Utama" + instruksi untuk satu konteks:
/// 0 = gempa (termasuk tsunami), 1 = gunung api, 2 = gerakan tanah.
///
/// Isi mengikuti data terbaru dari [HazardMonitor]. Pilihan posisi dalam/luar ruangan
/// untuk gempa tidak lagi dipilih di sini, melainkan di halaman Guard Alert.
class ConditionsAction extends StatelessWidget {
  final int contextSelected;
  final VoidCallback onOpenGuardAlert;

  const ConditionsAction({
    super.key,
    required this.contextSelected,
    required this.onOpenGuardAlert,
  });

  @override
  Widget build(BuildContext context) {
    final monitor = HazardMonitor.instance;

    return ListenableBuilder(
      listenable: monitor,
      builder: (context, _) {
        final g = monitor.guidanceFor(contextSelected);
        final tone = _ToneStyle.of(g.tone);

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFFE5E5E5), width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 16, 20, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Radar Ruangan & Zona Berlindung",
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF171717),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "Ketuk peta untuk pindah posisi • Offline: radar terkunci di lokasi terakhir",
                      style: TextStyle(fontSize: 15, color: Color(0xFF777777)),
                    ),
                  ],
                ),
              ),

              // MAP
              SizedBox(
                height: 450,
                width: double.infinity,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: InteractiveSafetyMap(contextSelected: contextSelected),
                    ),
                    // Gempa non-tsunami + posisi sudah dipilih: overlay zona
                    // perlindungan menimpa peta (peta tetap terlihat & bisa diketuk).
                    if (contextSelected == 0 &&
                        !monitor.tsunami &&
                        monitor.quakes.isNotEmpty &&
                        monitor.quakePosition != 0)
                      Positioned.fill(
                        child: QuakeZoneOverlay(
                          indoor: monitor.quakePosition == 1,
                        ),
                      ),
                  ],
                ),
              ),

              // RESPONS UTAMA
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            g.label,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF777777),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            g.title,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF171717),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: tone.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        g.badge,
                        style: TextStyle(
                          color: tone.foreground,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // INSTRUKSI
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
                decoration: const BoxDecoration(
                  color: Color(0xFFF9F9F9),
                  border: Border(top: BorderSide(color: Color(0xFFE5E5E5))),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      g.instruction,
                      style: const TextStyle(
                        fontSize: 16,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF222222),
                      ),
                    ),
                    if (g.needsPosition) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: onOpenGuardAlert,
                          icon: const Icon(Icons.notifications_active_rounded),
                          label: const Text(
                            "Buka Guard Alert & Pilih Posisi",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF800D1D),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    const Text(
                      "Sumber: MAGMA Indonesia, PVMBG. "
                      "Bukan kanal peringatan resmi PVMBG.",
                      style: TextStyle(fontSize: 12, color: Color(0xFF8A8A8A)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ToneStyle {
  final Color background;
  final Color foreground;
  const _ToneStyle(this.background, this.foreground);

  static _ToneStyle of(GuidanceTone t) {
    switch (t) {
      case GuidanceTone.danger:
        return const _ToneStyle(Color(0xFF800D1D), Colors.white);
      case GuidanceTone.safe:
        return const _ToneStyle(Color(0xFF101010), Color(0xFF4FC3F7));
      case GuidanceTone.info:
        return const _ToneStyle(Color(0xFFCDEBFB), Color(0xFF0B4F73));
      case GuidanceTone.caution:
        return const _ToneStyle(Color(0xFFFFE2A8), Color(0xFF6B4300));
      case GuidanceTone.neutral:
        return const _ToneStyle(Color(0xFFE6E6E6), Color(0xFF444444));
    }
  }
}
