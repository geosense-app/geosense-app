import 'package:material_ui/material_ui.dart';
import 'package:geosense_korelasi/models/geohazard_models.dart';
import 'package:geosense_korelasi/models/hazard_guidance.dart' show volcanoStatusName;
import 'package:geosense_korelasi/state/hazard_monitor.dart';

/// Kartu "DATA RESMI PVMBG" untuk halaman Radar (dipasang di bawah ConditionsAction).
///
/// Isinya mengikuti konteks yang dipilih dan data terbaru dari [HazardMonitor]
/// (GET /geohazard/nearby):
///   0 = gempa bumi, 1 = gunung api, 2 = gerakan tanah.
class HazardInfoCard extends StatelessWidget {
  final int contextSelected;

  const HazardInfoCard({super.key, required this.contextSelected});

  static const _ink = Color(0xFF171717);
  static const _muted = Color(0xFF6B6B6B);
  static const _maroon = Color(0xFF7A0C14);

  @override
  Widget build(BuildContext context) {
    final monitor = HazardMonitor.instance;

    return ListenableBuilder(
      listenable: monitor,
      builder: (context, _) {
        final c = _CardContent.from(
          contextSelected,
          monitor.snapshot,
          loading: monitor.loading,
          error: monitor.error,
        );

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBFB),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFFE6D5D8), width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              const Positioned.fill(
                child: CustomPaint(painter: _WavePainter()),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  alignment: Alignment.topCenter,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Chip + meta
                      Row(
                        children: [
                          _chip(c.chip, c.chipColor, c.chipTextColor),
                          const SizedBox(width: 10),
                          if (c.meta.isNotEmpty)
                            Expanded(
                              child: Text(
                                c.meta,
                                textAlign: TextAlign.right,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: _maroon,
                                ),
                              ),
                            )
                          else
                            const Spacer(),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Judul
                      Text(
                        c.title,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 22,
                          height: 1.2,
                          fontWeight: FontWeight.w800,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Deskripsi
                      Text.rich(
                        TextSpan(
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 15.5,
                            height: 1.4,
                            color: _muted,
                          ),
                          children: [
                            if (c.showSource) ...const [
                              TextSpan(text: 'Sumber resmi '),
                              TextSpan(
                                text: 'MAGMA Indonesia, PVMBG',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: _ink,
                                ),
                              ),
                              TextSpan(text: ': '),
                            ],
                            TextSpan(text: c.description),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      const Divider(height: 1, color: Color(0xFFE3D7D9)),
                      const SizedBox(height: 10),

                      // Footer
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              'Sumber: MAGMA Indonesia, PVMBG',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _footStyle,
                            ),
                          ),
                          SizedBox(width: 8),
                          Text('Bukan kanal resmi PVMBG', style: _footStyle),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static const _footStyle = TextStyle(
    fontFamily: 'Inter',
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    color: Color(0xFF555555),
  );

  Widget _chip(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
          color: fg,
        ),
      ),
    );
  }
}

// ───────────────────────── Isi kartu per konteks ─────────────────────────

class _CardContent {
  final String chip;
  final Color chipColor;
  final Color chipTextColor;
  final String meta;
  final String title;
  final String description;
  final bool showSource;

  _CardContent({
    required this.chip,
    required this.meta,
    required this.title,
    required this.description,
    Color? chipColor,
    Color? chipTextColor,
    this.showSource = true,
  })  : chipColor = chipColor ?? const Color(0xFF101010),
        chipTextColor = chipTextColor ?? const Color(0xFF4FC3F7);

  static const _official = 'DATA RESMI PVMBG';

  factory _CardContent.from(
    int ctx,
    GeohazardSnapshot? s, {
    required bool loading,
    required String? error,
  }) {
    if (s == null) {
      return _CardContent(
        chip: loading ? 'MEMUAT DATA' : 'DATA BELUM TERSEDIA',
        chipColor: const Color(0xFFE6E6E6),
        chipTextColor: const Color(0xFF444444),
        meta: '',
        title: loading ? 'Mengambil data terbaru…' : 'Data belum dapat dimuat',
        description: loading
            ? 'Menghubungi server untuk data kebencanaan di sekitar Anda.'
            : (error ?? 'Periksa koneksi internet lalu coba lagi.'),
        showSource: false,
      );
    }

    switch (ctx) {
      case 1:
        return _volcano(s);
      case 2:
        return _ground(s);
      default:
        return _quake(s);
    }
  }

  // 0 — Gempa bumi
  static _CardContent _quake(GeohazardSnapshot s) {
    final q = s.primaryQuake;
    if (q == null) {
      return _empty(
        s,
        title: 'Tidak ada gempa terdeteksi',
        unavailableKey: 'gempa_bumi',
        text: 'Tidak ada gempa dalam radius ${_n(s.query.quakeRadiusKm)} km '
            'selama ${_n(s.query.quakeMaxAgeHours)} jam terakhir.',
      );
    }

    final lokasi = [q.kotaTerdekat, q.lokasi]
        .where((e) => e.isNotEmpty)
        .toSet()
        .join(', ');
    final parts = <String>[
      if (q.intensitas != null)
        'Guncangan dirasakan skala ${q.intensitas}${lokasi.isEmpty ? '' : ' di $lokasi'}.'
      else if (lokasi.isNotEmpty)
        'Gempa terjadi di sekitar $lokasi.',
      if (q.distanceKm > 0) 'Berjarak ${_n(q.distanceKm)} km dari lokasi Anda.',
      q.berpotensiTsunami ? 'Berpotensi tsunami.' : 'Tidak berpotensi tsunami.',
      if (s.gempa.length > 1) '(+${s.gempa.length - 1} gempa lain di sekitar)',
    ];

    return _CardContent(
      chip: _official,
      meta: 'M ${_n(q.magnitude)} • Kedalaman ${_n(q.kedalaman)} km',
      title: q.judul,
      description: parts.join(' '),
      chipColor: q.berpotensiTsunami ? const Color(0xFF800D1D) : null,
      chipTextColor: q.berpotensiTsunami ? Colors.white : null,
    );
  }

  // 1 — Gunung api
  static _CardContent _volcano(GeohazardSnapshot s) {
    final v = s.primaryVolcano;
    if (v == null) {
      return _empty(
        s,
        title: 'Tidak ada gunung api berstatus waspada',
        unavailableKey: 'gunung_api',
        text: 'Tidak ada gunung api berstatus '
            '${volcanoStatusName(s.query.volcanoMinStatus)} atau lebih '
            'dalam radius ${_n(s.query.volcanoRadiusKm)} km.',
      );
    }

    final parts = <String>[
      'Berstatus ${v.statusLabel.isEmpty ? volcanoStatusName(v.status) : v.statusLabel}, '
          'berjarak ${_n(v.distanceKm)} km dari lokasi Anda.',
      if (v.rekomendasi.isNotEmpty) v.rekomendasi,
      if (s.gunungApi.length > 1)
        '(+${s.gunungApi.length - 1} gunung api lain)',
    ];

    final danger = v.status >= 3;
    return _CardContent(
      chip: _official,
      chipColor: danger ? const Color(0xFF800D1D) : const Color(0xFFFFE2A8),
      chipTextColor: danger ? Colors.white : const Color(0xFF6B4300),
      meta: '${volcanoStatusName(v.status)} (level ${v.status}) • '
          '${_n(v.elevation)} mdpl',
      title: 'Gunung Api ${v.nama}',
      description: parts.join(' '),
    );
  }

  // 2 — Gerakan tanah
  static _CardContent _ground(GeohazardSnapshot s) {
    final g = s.primaryGroundMovement;
    if (g == null) {
      return _empty(
        s,
        title: 'Tidak ada gerakan tanah terdeteksi',
        unavailableKey: 'gerakan_tanah',
        text: 'Tidak ada laporan dalam radius ${_n(s.query.groundMovementRadiusKm)} km '
            'selama ${_n(s.query.groundMovementMaxAgeHours)} jam terakhir.',
      );
    }

    final lokasi = [g.kelurahan, g.kecamatan, g.kabupatenKota, g.provinsi]
        .where((e) => e.isNotEmpty)
        .join(', ');
    final parts = <String>[
      if (g.deskripsi.isNotEmpty) g.deskripsi,
      if (lokasi.isNotEmpty) 'Lokasi: $lokasi.',
      if (g.rekomendasi != null) g.rekomendasi!,
      if (s.gerakanTanah.length > 1)
        '(+${s.gerakanTanah.length - 1} laporan lain)',
    ];

    return _CardContent(
      chip: _official,
      meta: '${_n(g.distanceKm)} km • ${_ago(g.ageMinutes)}',
      title: g.judul.isEmpty ? 'Gerakan Tanah' : g.judul,
      description: parts.join(' '),
    );
  }

  static _CardContent _empty(
    GeohazardSnapshot s, {
    required String title,
    required String unavailableKey,
    required String text,
  }) {
    // "Kosong" bukan berarti "aman" bila backend gagal memuat sumbernya.
    final failed = s.unavailable.contains(unavailableKey);
    return _CardContent(
      chip: failed ? 'DATA TIDAK TERSEDIA' : _official,
      chipColor: failed ? const Color(0xFFFFE2A8) : const Color(0xFF101010),
      chipTextColor: failed ? const Color(0xFF6B4300) : const Color(0xFF4FC3F7),
      meta: '',
      title: failed ? 'Sumber data sedang gangguan' : title,
      description: failed
          ? 'Server belum dapat memuat data ini. Kondisi kosong belum tentu aman, '
              'tetap waspada dan pantau kanal resmi.'
          : text,
    );
  }
}

/// Angka gaya Indonesia: 5.8 -> "5,8", 10.0 -> "10", 1234 -> "1.234".
String _n(double v) {
  final isInt = v == v.roundToDouble();
  final fixed = isInt ? v.round().toString() : v.toStringAsFixed(1);
  final parts = fixed.split('.');
  final intPart = parts[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return parts.length > 1 ? '$intPart,${parts[1]}' : intPart;
}

String _ago(int minutes) {
  if (minutes < 1) return 'baru saja';
  if (minutes < 60) return '$minutes mnt lalu';
  if (minutes < 60 * 24) return '${minutes ~/ 60} jam lalu';
  return '${minutes ~/ (60 * 24)} hari lalu';
}

/// Garis gelombang halus di latar kartu (seperti pada desain).
class _WavePainter extends CustomPainter {
  const _WavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFFE9C9CF).withValues(alpha: 0.55);

    for (var i = 0; i < 3; i++) {
      final y = size.height * (0.62 + i * 0.07);
      final path = Path()..moveTo(0, y);
      path.cubicTo(
        size.width * 0.25, y - 26,
        size.width * 0.55, y + 30,
        size.width, y - 12,
      );
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
