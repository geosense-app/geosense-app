import 'package:material_ui/material_ui.dart';
import 'package:geosense_korelasi/components/radar/context_config.dart';
import 'package:geosense_korelasi/components/radar/context_hero_card.dart';
import 'package:geosense_korelasi/components/radar/context_tile.dart';
import 'package:geosense_korelasi/state/hazard_monitor.dart';

/// Bagian atas halaman Radar: kartu hero hitam + tiga tombol konteks.
///
/// [onChanged]   dipanggil saat konteks berganti (0 gempa, 1 gunung api, 2 gerak lateral).
/// [onActionTap] dipanggil saat tombol aksi hero ditekan; Radar memakainya
///               untuk scroll otomatis ke ConditionsAction.
class ContextSelection extends StatefulWidget {
  final ValueChanged<int> onChanged;
  final VoidCallback onActionTap;

  const ContextSelection({
    super.key,
    required this.onChanged,
    required this.onActionTap,
  });

  @override
  State<ContextSelection> createState() => _ContextSelectionState();
}

class _ContextSelectionState extends State<ContextSelection> {
  int contextSelected = 0;

  static const double _tileHeight = 124;
  static const double _overlap = 30; // tinggi tile yang menimpa area hitam
  static const double _bottomPad = 14;

  void selectContext(int value) {
    if (value == contextSelected) return;
    setState(() => contextSelected = value);
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: HazardMonitor.instance,
      builder: (context, _) {
        final snapshot = HazardMonitor.instance.snapshot;
        final spec = ContextSpec.all[contextSelected];
        final active = ContextStatus.isActive(contextSelected, snapshot);

        // Full-bleed: tanpa margin, sudut, atau border, menyatu dengan halaman.
        return SizedBox(
          width: double.infinity,
          child: Stack(
            children: [
              Column(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: ContextHeroCard(
                      key: ValueKey('$contextSelected-$active'),
                      eyebrow: ContextStatus.eyebrow(contextSelected, snapshot),
                      title: active ? spec.title : spec.idleTitle,
                      subtitle: active ? spec.subtitle : spec.idleSubtitle,
                      ctaLabel: spec.ctaLabel,
                      mascotAsset: spec.mascot,
                      onCtaTap: widget.onActionTap,
                    ),
                  ),
                  // Ruang untuk bagian tile yang berada di luar area hitam.
                  const SizedBox(height: _tileHeight - _overlap + _bottomPad),
                ],
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: _bottomPad,
                height: _tileHeight,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < ContextSpec.all.length; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(
                        child: ContextTile(
                          icon: ContextSpec.all[i].icon,
                          label: ContextSpec.all[i].tileLabel,
                          subtitle: ContextStatus.tileSubtitle(i, snapshot),
                          selected: i == contextSelected,
                          onTap: () => selectContext(i),
                        ),
                      ),
                    ],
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
