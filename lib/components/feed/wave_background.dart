import 'package:material_ui/material_ui.dart';
import 'package:geosense_korelasi/components/feed/feed_styles.dart';

/// Dekorasi kartu: garis gelombang tipis + panel tint di sisi kanan.
class WaveBackground extends StatelessWidget {
  const WaveBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: CustomPaint(painter: _WavePainter())),
        child,
      ],
    );
  }
}

class _WavePainter extends CustomPainter {
  const _WavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final panel = Path()
      ..moveTo(size.width * 0.78, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width * 0.9, size.height)
      ..close();
    canvas.drawPath(panel, Paint()..color = FeedColors.sideTint);

    final line = Paint()
      ..color = FeedColors.waveLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (var i = 0; i < 3; i++) {
      final y = size.height * (0.35 + i * 0.18);
      final path = Path()..moveTo(0, y);
      for (double x = 0; x < size.width; x += size.width / 4) {
        path.quadraticBezierTo(x + size.width / 8, y - 10, x + size.width / 4, y);
      }
      canvas.drawPath(path, line);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
