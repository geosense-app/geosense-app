import 'package:material_ui/material_ui.dart';
import 'package:geosense_korelasi/components/bar/bottom_navbar.dart';
import 'package:geosense_korelasi/components/bar/upper_navbar.dart';
import 'package:geosense_korelasi/models/korelasi_response.dart';
import 'package:geosense_korelasi/pages/feed/main.dart';
import 'package:geosense_korelasi/pages/radar/main.dart';
import 'package:geosense_korelasi/screens/keluarga_screen.dart';
import 'package:geosense_korelasi/screens/korelasi_screen.dart';
import 'package:geosense_korelasi/screens/panduan_screen.dart';
import 'package:geosense_korelasi/services/korelasi_api.dart';
import 'package:geosense_korelasi/services/location_service.dart';
import 'package:geosense_korelasi/services/panduan_repository.dart';
import 'package:geosense_korelasi/services/titik_kumpul_api.dart';
import 'package:geosense_korelasi/services/titik_pantau_storage.dart';

/// Kerangka navigasi utama: BottomNavbar + halaman per tab.
/// Urutan tab mengikuti BottomNavbar:
/// 0 Feed, 1 Korelasi, 2 Radar Utama, 3 Panduan, 4 Keluarga.
///
/// Parameter service bersifat opsional (untuk injeksi saat testing);
/// bila null, tiap layar membuat service default-nya sendiri.
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    this.api,
    this.panduanRepository,
    this.titikKumpulApi,
    this.locationService,
    this.titikPantauStorage,
  });

  final KorelasiApi? api;
  final PanduanRepository? panduanRepository;
  final TitikKumpulApi? titikKumpulApi;
  final LocationService? locationService;
  final TitikPantauStorage? titikPantauStorage;

  static const int feedIndex = 0;
  static const int korelasiIndex = 1;
  static const int radarIndex = 2;
  static const int panduanIndex = 3;
  static const int keluargaIndex = 4;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = MainShell.radarIndex; // halaman utama = Radar

  /// Hasil korelasi terbaru; dibagikan dari tab Korelasi ke tab Keluarga.
  KorelasiResponse? _latestKorelasi;

  void _onKorelasiLoaded(KorelasiResponse loaded) {
    setState(() => _latestKorelasi = loaded);
  }

  /// Layar Korelasi/Panduan/Keluarga tidak punya app bar sendiri; pasang
  /// UpperNavbar yang sama seperti halaman Feed dan Radar.
  Widget _withUpperNavbar(Widget screen) {
    return Scaffold(
      appBar: const UpperNavbar(),
      backgroundColor: const Color(0xFFEEEEEE),
      body: screen,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEEEEEE),
      // IndexedStack menjaga state tiap tab (peta Radar tidak dibuat ulang).
      body: IndexedStack(
        index: _index,
        children: [
          const Feed(),
          _withUpperNavbar(
            KorelasiScreen(
              api: widget.api,
              locationService: widget.locationService,
              onKorelasiLoaded: _onKorelasiLoaded,
            ),
          ),
          const Radar(),
          _withUpperNavbar(
            PanduanScreen(
              active: _index == MainShell.panduanIndex,
              repository: widget.panduanRepository,
              titikKumpulApi: widget.titikKumpulApi,
              locationService: widget.locationService,
            ),
          ),
          _withUpperNavbar(
            KeluargaScreen(
              active: _index == MainShell.keluargaIndex,
              api: widget.api,
              korelasi: _latestKorelasi,
              onKorelasiLoaded: _onKorelasiLoaded,
              storage: widget.titikPantauStorage,
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavbar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}
