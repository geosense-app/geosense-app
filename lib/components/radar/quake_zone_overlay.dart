import 'package:material_ui/material_ui.dart';

/// Overlay zona perlindungan gempa non-tsunami yang menimpa peta.
/// Peta di bawahnya tetap terlihat (latar semi-transparan) dan tetap bisa
/// diketuk karena overlay dibungkus [IgnorePointer].
class QuakeZoneOverlay extends StatelessWidget {
  /// true = di dalam gedung/rumah, false = di luar ruangan.
  final bool indoor;

  const QuakeZoneOverlay({super.key, required this.indoor});

  static const _maroon = Color(0xFF7A0C14);

  @override
  Widget build(BuildContext context) {
    final title =
        indoor ? 'ZONA DALAM GEDUNG / RUMAH' : 'ZONA LUAR RUANGAN / AREA TERBUKA';
    final safe = indoor ? 'KOLONG' : 'MERUNDUK';
    final safeNote = indoor ? 'BERLINDUNG DI SINI' : 'LINDUNGI KEPALA & LEHER';
    final dangerTop = indoor ? 'KACA /\nLEMARI' : 'TIANG /\nREKLAME';
    final dangerBottom = indoor ? 'KABEL /\nDINDING' : 'GEDUNG /\nKACA';

    return IgnorePointer(
      child: Center(
        child: Container(
          width: 298.32000732421875,
          height: 255.44000244140625,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: const Color(0xFF111111), width: 2),
          ),
          child: Stack(
            children: [
              // Judul zona
              Positioned(
                left: 16,
                top: 14,
                right: 110,
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF555555),
                  ),
                ),
              ),

              // Zona aman (tengah)
              Align(
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 92,
                      height: 92,
                      decoration: const BoxDecoration(
                        color: Color(0xFFCDEBFB),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF101010),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: const Color(0xFF4FC3F7), width: 1.5),
                        ),
                        child: Text(
                          safe,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF4FC3F7),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      safeNote,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF111111),
                      ),
                    ),
                  ],
                ),
              ),

              // Zona bahaya
              Positioned(right: 14, top: 14, child: _danger(dangerTop)),
              Positioned(left: 14, bottom: 14, child: _danger(dangerBottom)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _danger(String text) {
    return CustomPaint(
      painter: const _DashedRRectPainter(color: _maroon, radius: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFE9CDD1).withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            height: 1.25,
            fontWeight: FontWeight.w800,
            color: _maroon,
          ),
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  final Color color;
  final double radius;
  const _DashedRRectPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = color;

    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(radius),
      ));

    const dash = 5.0, gap = 4.0;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + dash), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter old) =>
      old.color != color || old.radius != radius;
}
