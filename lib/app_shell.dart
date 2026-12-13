import 'package:material_ui/material_ui.dart';

import 'models/korelasi_response.dart';
import 'screens/keluarga_screen.dart';
import 'screens/korelasi_screen.dart';
import 'screens/panduan_screen.dart';
import 'services/korelasi_api.dart';
import 'services/location_service.dart';
import 'services/panduan_repository.dart';
import 'services/titik_kumpul_api.dart';
import 'services/titik_pantau_storage.dart';
import 'widgets/geosense_header.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    Key? key,
    this.api,
    this.panduanRepository,
    this.titikKumpulApi,
    this.locationService,
    this.titikPantauStorage,
  }) : super(key: key);

  final KorelasiApi? api;
  final PanduanRepository? panduanRepository;
  final TitikKumpulApi? titikKumpulApi;
  final LocationService? locationService;
  final TitikPantauStorage? titikPantauStorage;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const Color _maroon = Color(0xFF78131F);
  static const Color _muted = Color(0xFF777477);

  int _selectedIndex = 1;
  KorelasiResponse? _latestKorelasi;

  static const List<String> _labels = [
    'Feed',
    'Korelasi',
    'Radar Utama',
    'Panduan',
    'Keluarga',
  ];

  static const List<IconData> _icons = [
    Icons.dynamic_feed_outlined,
    Icons.hub_outlined,
    Icons.explore_outlined,
    Icons.menu_book_outlined,
    Icons.groups_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEEEEEE),
      body: SafeArea(
        child: _constrainContent(
          IndexedStack(
            index: _selectedIndex,
            children: [
              _placeholder(),
              KorelasiScreen(
                api: widget.api,
                locationService: widget.locationService,
                onKorelasiLoaded: (KorelasiResponse loaded) {
                  setState(() => _latestKorelasi = loaded);
                },
              ),
              _placeholder(),
              PanduanScreen(
                active: _selectedIndex == 3,
                repository: widget.panduanRepository,
                titikKumpulApi: widget.titikKumpulApi,
                locationService: widget.locationService,
              ),
              KeluargaScreen(
                active: _selectedIndex == 4,
                api: widget.api,
                korelasi: _latestKorelasi,
                onKorelasiLoaded: (KorelasiResponse loaded) {
                  setState(() => _latestKorelasi = loaded);
                },
                storage: widget.titikPantauStorage,
              ),
            ],
          ),
          expandHeight: true,
        ),
      ),
      bottomNavigationBar: _constrainContent(_buildNavigationBar()),
    );
  }

  Widget _constrainContent(Widget child, {bool expandHeight = false}) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth > 600
            ? 430
            : constraints.maxWidth;
        return Center(
          heightFactor: expandHeight ? null : 1,
          child: SizedBox(
            width: width,
            height: expandHeight && constraints.hasBoundedHeight
                ? constraints.maxHeight
                : null,
            child: child,
          ),
        );
      },
    );
  }

  Widget _placeholder() {
    return const Column(
      children: [
        GeoSenseHeader(),
        Expanded(
          child: Center(
            child: Text(
              'Segera hadir',
              style: TextStyle(
                color: Color(0xFF777477),
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNavigationBar() {
    return SafeArea(
      top: false,
      child: Container(
        height: 82,
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE7E4E5))),
        ),
        child: Row(
          children: List<Widget>.generate(_labels.length, (int index) {
            if (index == 2) {
              return Expanded(child: _buildRadarButton(index));
            }
            return Expanded(child: _buildNavItem(index));
          }),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index) {
    final bool selected = _selectedIndex == index;
    final Color color = selected ? _maroon : _muted;
    return Semantics(
      button: true,
      selected: selected,
      label: _labels[index],
      child: InkWell(
        key: Key('nav-${_labels[index].toLowerCase().replaceAll(' ', '-')}'),
        onTap: () => setState(() => _selectedIndex = index),
        child: SizedBox.expand(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(_icons[index], color: color, size: 22),
              const SizedBox(height: 4),
              Text(
                _labels[index],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRadarButton(int index) {
    final bool selected = _selectedIndex == index;
    return Semantics(
      button: true,
      selected: selected,
      label: _labels[index],
      child: InkWell(
        key: const Key('nav-radar-utama'),
        onTap: () => setState(() => _selectedIndex = index),
        child: SizedBox.expand(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Transform.translate(
                offset: const Offset(0, -10),
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: const Color(0xFF211013),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 4),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x22000000),
                        blurRadius: 9,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.explore_outlined,
                    color: Color(0xFF78D5FF),
                    size: 27,
                  ),
                ),
              ),
              Text(
                _labels[index],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? _maroon : _muted,
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
