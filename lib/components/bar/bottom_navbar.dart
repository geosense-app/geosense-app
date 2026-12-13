import 'package:material_ui/material_ui.dart';

/// Bottom navigation: bar rendah dengan tombol Radar yang menonjol keluar
/// dari bar. Urutan tab: Feed, Korelasi, Radar, Panduan, Keluarga.
class BottomNavbar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const BottomNavbar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const int radarIndex = 2;

  // Ukuran. Tinggi bar sebenarnya hanya [_barHeight]; sisanya adalah ruang
  // untuk lingkaran Radar yang menonjol ke atas. Ruang itu berada di dalam area
  // bottomNavigationBar agar ketukan pada bagian yang menonjol tetap diterima.
  static const double _barHeight = 54;
  static const double _circleSize = 62;
  static const double _protrusion = 26;
  static const double _totalHeight = _barHeight + _protrusion;

  static const Color _selected = Colors.black;
  static const Color _unselected = Colors.grey;
  static const Color _ring = Color(0xFFEEEEEE); // sama dengan warna latar halaman
  static const Color _cyan = Colors.lightBlueAccent;

  static const List<IconData> _icons = [
    Icons.rss_feed,
    Icons.bolt,
    Icons.explore_outlined,
    Icons.shield_outlined,
    Icons.people_outline,
  ];

  static const List<String> _labels = [
    'Feed',
    'Korelasi',
    'Radar',
    'Panduan',
    'Keluarga',
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SizedBox(
        height: _totalHeight,
        child: Stack(
          children: [
            // Bar putih (rendah) di bagian bawah.
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: _barHeight,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFE7E4E5))),
                ),
              ),
            ),
            Row(
              children: [
                for (var i = 0; i < _labels.length; i++)
                  Expanded(
                    child: i == radarIndex ? _radarItem(i) : _regularItem(i),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _regularItem(int index) {
    final selected = currentIndex == index;
    final color = selected ? _selected : _unselected;

    return Semantics(
      button: true,
      selected: selected,
      label: _labels[index],
      // Padding di luar InkWell: efek klik/hover hanya muncul di dalam bar,
      // tidak di ruang kosong di atasnya.
      child: Padding(
        padding: const EdgeInsets.only(top: _protrusion),
        child: InkWell(
          onTap: () => onTap(index),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(_icons[index], color: color, size: 22),
              const SizedBox(height: 2),
              Text(
                _labels[index],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _radarItem(int index) {
    final selected = currentIndex == index;

    return Semantics(
      button: true,
      selected: selected,
      label: _labels[index],
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(index),
        child: Column(
          children: [
            Container(
              width: _circleSize,
              height: _circleSize,
              decoration: BoxDecoration(
                color: Colors.black,
                shape: BoxShape.circle,
                border: Border.all(color: _ring, width: 5),
              ),
              child: Icon(
                selected ? Icons.explore : Icons.explore_outlined,
                color: _cyan,
                size: 30,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              _labels[index],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? _selected : _unselected,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
