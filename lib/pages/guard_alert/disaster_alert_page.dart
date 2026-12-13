import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geosense_korelasi/models/disaster_alert.dart';
import 'package:geosense_korelasi/models/geohazard_models.dart';
import 'package:geosense_korelasi/state/hazard_monitor.dart';

/// Halaman Guard Alert. Seluruh isi dibaca langsung dari [HazardMonitor]
/// (tanpa request tambahan ke backend) dan ikut berubah saat polling berikutnya.
///
/// - Pilihan "di dalam / di luar ruangan" hanya muncul untuk gempa non-tsunami,
///   dan disimpan di [HazardMonitor.quakePosition] (dibaca juga oleh kartu Radar).
/// - Tsunami tidak menanyakan posisi.
/// - Bila semua kejadian sudah berakhir, halaman berubah menjadi status aman.
class DisasterAlertPage extends StatefulWidget {
  const DisasterAlertPage({super.key});

  @override
  State<DisasterAlertPage> createState() => _DisasterAlertPageState();
}

class _DisasterAlertPageState extends State<DisasterAlertPage>
    with SingleTickerProviderStateMixin {
  static const _redDark = Color(0xFF7B0D17);
  static const _redLight = Color(0xFFB3202C);

  final HazardMonitor _monitor = HazardMonitor.instance;

  late final AnimationController _blink;
  late final Animation<Color?> _bg;

  String? _selectedKey;

  @override
  void initState() {
    super.initState();
    _blink = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);
    _bg = ColorTween(begin: _redDark, end: _redLight).animate(
      CurvedAnimation(parent: _blink, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  /// Simpan posisi lalu langsung kembali ke Radar (seperti tombol "LIHAT RADAR"),
  /// tempat panduan & overlay zona perlindungan ditampilkan.
  void _choosePosition(int value) {
    _monitor.setQuakePosition(value);
    Navigator.of(context).maybePop();
  }

  String get _timeWib {
    final t = DateTime.now().toUtc().add(const Duration(hours: 7));
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} WIB';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _monitor,
      builder: (context, _) {
        final alerts = _monitor.alerts;
        if (alerts.isEmpty) {
          return _SafeView(onClose: () => Navigator.of(context).maybePop());
        }

        final alert = alerts.firstWhere(
          (a) => a.key == _selectedKey,
          orElse: () => alerts.first,
        );

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: AnimatedBuilder(
            animation: _bg,
            builder: (context, child) => Scaffold(
              backgroundColor: _bg.value,
              body: child,
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  children: [
                    _TopBar(
                      time: _timeWib,
                      onClose: () => Navigator.of(context).maybePop(),
                    ),
                    if (alerts.length > 1) ...[
                      const SizedBox(height: 12),
                      _AlertChips(
                        alerts: alerts,
                        selectedKey: alert.key,
                        onSelected: (k) => setState(() => _selectedKey = k),
                      ),
                    ],
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) => SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints:
                                BoxConstraints(minHeight: constraints.maxHeight),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _WarningIcon(),
                                const SizedBox(height: 20),
                                Text(
                                  alert.title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    height: 1.15,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  alert.description,
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.85),
                                    fontSize: 14,
                                    height: 1.3,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _ActionCard(actions: alert.actions),
                                const SizedBox(height: 14),
                                Text(
                                  'Sumber: MAGMA Indonesia, PVMBG. '
                                  'Bukan kanal peringatan resmi PVMBG.',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.6),
                                    fontSize: 11,
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (alert.asksPosition)
                      Row(
                        children: [
                          Expanded(
                            child: _WhiteButton(
                              icon: Icons.home_rounded,
                              label: 'DI DALAM RUANGAN',
                              selected: _monitor.quakePosition == 1,
                              onTap: () => _choosePosition(1),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _WhiteButton(
                              icon: Icons.park_rounded,
                              label: 'DI LUAR RUANGAN',
                              selected: _monitor.quakePosition == 2,
                              onTap: () => _choosePosition(2),
                            ),
                          ),
                        ],
                      )
                    else
                      _WhiteButton(
                        icon: Icons.explore_outlined,
                        label: 'LIHAT RADAR',
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────
// WIDGETS
// ─────────────────────────────────────────────────────────────

class _SafeView extends StatelessWidget {
  final VoidCallback onClose;
  const _SafeView({required this.onClose});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF0F2A1D),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    onPressed: onClose,
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ),
                const Spacer(),
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.check_rounded,
                      size: 38, color: Color(0xFF0F2A1D)),
                ),
                const SizedBox(height: 20),
                const Text(
                  'TIDAK ADA PERINGATAN AKTIF',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Data MAGMA terbaru tidak menunjukkan kejadian di sekitar Anda. '
                  'Tetap waspada dan pantau kanal resmi PVMBG/BMKG.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 14,
                    height: 1.3,
                  ),
                ),
                const Spacer(),
                _WhiteButton(
                  icon: Icons.explore_outlined,
                  label: 'TUTUP',
                  onTap: onClose,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String time;
  final VoidCallback onClose;
  const _TopBar({required this.time, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF1A0C0F),
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Text(
            'DND-OVERRIDE ALARM',
            style: TextStyle(
              color: Color(0xFF4FC3F7),
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Row(
          children: [
            Text(
              '$time • SILENT BYPASSED',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 4),
            InkWell(
              onTap: onClose,
              borderRadius: BorderRadius.circular(20),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close_rounded, color: Colors.white, size: 22),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AlertChips extends StatelessWidget {
  final List<DisasterAlert> alerts;
  final String selectedKey;
  final ValueChanged<String> onSelected;

  const _AlertChips({
    required this.alerts,
    required this.selectedKey,
    required this.onSelected,
  });

  IconData _icon(HazardType t) {
    switch (t) {
      case HazardType.gempa:
        return Icons.vibration_rounded;
      case HazardType.gunungApi:
        return Icons.landscape_rounded;
      case HazardType.gerakanTanah:
        return Icons.terrain_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: alerts.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final a = alerts[i];
          final sel = a.key == selectedKey;
          return InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => onSelected(a.key),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: sel ? Colors.white : const Color(0xFF1A0C0F),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Icon(_icon(a.type),
                      size: 16, color: sel ? Colors.black87 : Colors.white),
                  const SizedBox(width: 6),
                  Text(
                    a.chipLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: sel ? Colors.black87 : Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WarningIcon extends StatelessWidget {
  const _WarningIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Icon(
        Icons.warning_amber_rounded,
        size: 38,
        color: Color(0xFF7B0D17),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final List<String> actions;
  const _ActionCard({required this.actions});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A0C0F),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TINDAKAN WAJIB SEKARANG:',
            style: TextStyle(
              color: Color(0xFF4FC3F7),
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < actions.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == actions.length - 1 ? 0 : 8),
              child: Text(
                '${i + 1}. ${actions[i]}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  height: 1.25,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WhiteButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool selected;

  const _WhiteButton({
    required this.icon,
    required this.label,
    this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFF4FC3F7) : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(selected ? Icons.check_circle_rounded : icon,
                  size: 18, color: Colors.black87),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
