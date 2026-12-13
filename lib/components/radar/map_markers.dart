import 'package:material_ui/material_ui.dart';

const Color _maroon = Color(0xFF800D1D);

/// Marker episenter gempa: lingkaran transparan bercincin + titik pusat,
/// dengan label "Episenter ..." di bawahnya. Tidak interaktif.
/// Titik pusat lingkaran tepat berada di koordinat kejadian.
class EpicenterMarker extends StatelessWidget {
  /// Jarak dari posisi pengguna (km). Null jika posisi pengguna belum ada.
  final double? distanceKm;

  const EpicenterMarker({super.key, this.distanceKm});

  static const double size = 64;

  String get _label {
    final d = distanceKm;
    if (d == null) return 'Episenter';
    final text = d < 100 ? d.toStringAsFixed(1) : d.toStringAsFixed(0);
    return 'Episenter ${text.replaceAll('.', ',')} km';
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _maroon.withValues(alpha: 0.2),
              border: Border.all(color: _maroon, width: 4),
            ),
            alignment: Alignment.center,
            child: Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: _maroon,
              ),
            ),
          ),
          Positioned(
            top: size + 4,
            left: -80,
            right: -80,
            child: Text(
              _label,
              textAlign: TextAlign.center,
              maxLines: 1,
              softWrap: false,
              style: const TextStyle(
                color: _maroon,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                shadows: [
                  Shadow(color: Colors.white, blurRadius: 4),
                  Shadow(color: Colors.white, blurRadius: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Marker umum untuk titik kejadian (gunung api, gerakan tanah): lingkaran bercincin +
/// ikon di tengah dan label di bawahnya. Tidak interaktif; titik pusat tepat di koordinat.
class HazardPointMarker extends StatelessWidget {
  final IconData icon;
  final String label;

  const HazardPointMarker({super.key, required this.icon, required this.label});

  static const double size = 64;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _maroon.withValues(alpha: 0.2),
              border: Border.all(color: _maroon, width: 4),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: _maroon, size: 30),
          ),
          Positioned(
            top: size + 4,
            left: -80,
            right: -80,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              softWrap: false,
              style: const TextStyle(
                color: _maroon,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                shadows: [
                  Shadow(color: Colors.white, blurRadius: 4),
                  Shadow(color: Colors.white, blurRadius: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Marker posisi pengguna: titik hitam bercincin biru muda
/// dengan tooltip hitam "Posisi Anda" di atasnya.
class UserPositionMarker extends StatelessWidget {
  const UserPositionMarker({super.key});

  static const double size = 28;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Colors.black,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF4FB3F6), width: 4),
          ),
        ),
        Positioned(
          bottom: size + 6,
          left: -40,
          right: -40,
          child: Center(
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Posisi Anda',
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
