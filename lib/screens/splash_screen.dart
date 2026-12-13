import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class GeoSenseSplashScreen extends StatefulWidget {
  const GeoSenseSplashScreen({
    Key? key,
    required this.homeBuilder,
    this.initialize,
  }) : super(key: key);

  final WidgetBuilder homeBuilder;
  final Future<void> Function()? initialize;

  @override
  State<GeoSenseSplashScreen> createState() => _GeoSenseSplashScreenState();
}

class _GeoSenseSplashScreenState extends State<GeoSenseSplashScreen> {
  static const Color _navy = Color(0xFF071B2D);
  static const Color _cyan = Color(0xFF55DDF5);
  static const Duration _minimumDisplayDuration = Duration(milliseconds: 1500);
  bool _navigationStarted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _waitForInitializationAndNavigate();
    });
  }

  Future<void> _waitForInitializationAndNavigate() async {
    final Future<void> minimumDisplay = Future<void>.delayed(
      _minimumDisplayDuration,
    );
    final Future<void> initialization = widget.initialize == null
        ? Future<void>.value()
        : Future<void>.sync(widget.initialize!);

    try {
      await Future.wait<void>(<Future<void>>[minimumDisplay, initialization]);
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'GeoSense splash initialization',
        ),
      );
    }

    if (!mounted || _navigationStarted) return;
    _navigationStarted = true;
    Navigator.of(context).pushReplacement<void, void>(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (context, animation, secondaryAnimation) =>
            widget.homeBuilder(context),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double logoSize = (constraints.maxWidth * 0.46)
                .clamp(144.0, 224.0)
                .toDouble();

            return Stack(
              children: [
                const Positioned.fill(
                  child: CustomPaint(painter: _RadarDecorationPainter()),
                ),
                SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 36,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset(
                              'assets/images/logo.png',
                              width: logoSize,
                              height: logoSize,
                              fit: BoxFit.contain,
                              semanticLabel: 'Logo GeoSense',
                            ),
                            const SizedBox(height: 22),
                            const Text(
                              'GeoSense',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.8,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Disaster Intelligence & Family Safety',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _cyan,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.35,
                              ),
                            ),
                            const SizedBox(height: 38),
                            const SizedBox(
                              width: 25,
                              height: 25,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: _cyan,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RadarDecorationPainter extends CustomPainter {
  const _RadarDecorationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height * 0.43);
    final double radius = math.min(size.width * 0.72, size.height * 0.46);
    final Paint gridPaint = Paint()
      ..color = const Color(0x1855DDF5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (final double fraction in <double>[0.58, 0.82, 1.06]) {
      canvas.drawCircle(center, radius * fraction, gridPaint);
    }

    for (final double angle in <double>[
      -math.pi / 2,
      -math.pi / 6,
      math.pi / 6,
      math.pi / 2,
      5 * math.pi / 6,
      7 * math.pi / 6,
    ]) {
      final Offset end =
          center + Offset(math.cos(angle), math.sin(angle)) * radius;
      canvas.drawLine(center, end, gridPaint);
    }

    final Paint sweepPaint = Paint()
      ..color = const Color(0x2855DDF5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.82),
      -math.pi * 0.78,
      math.pi * 0.4,
      false,
      sweepPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RadarDecorationPainter oldDelegate) => false;
}
