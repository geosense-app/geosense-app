import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geosense_korelasi/components/radar/map_markers.dart';
import 'package:geosense_korelasi/models/hazard_guidance.dart';
import 'package:geosense_korelasi/services/location_provider.dart';
import 'package:geosense_korelasi/state/hazard_monitor.dart';
import 'package:geosense_korelasi/state/offline_mode.dart';

/// Peta Radar. Titik kejadian (episenter / gunung api / gerakan tanah) berasal dari
/// [HazardMonitor] (GET /geohazard/nearby) dan mengikuti konteks yang dipilih.
/// Bila tidak ada kejadian, tidak ada titik bahaya yang digambar.
class InteractiveSafetyMap extends StatefulWidget {
  /// 0 = gempa, 1 = gunung api, 2 = gerakan tanah.
  final int contextSelected;

  const InteractiveSafetyMap({super.key, this.contextSelected = 0});

  @override
  State<InteractiveSafetyMap> createState() => _InteractiveSafetyMapState();
}

class _InteractiveSafetyMapState extends State<InteractiveSafetyMap> {
  final MapController mapController = MapController();
  final HazardMonitor _monitor = HazardMonitor.instance;

  LatLng? userLocation;
  LatLng? selectedLocation;

  bool isLoading = true;
  String? locationError;

  bool _mapReady = false;
  String _markerSignature = '';

  @override
  void initState() {
    super.initState();
    _markerSignature = _signature();
    _monitor.addListener(_onMonitorChanged);
    OfflineMode.instance.addListener(_onOfflineChanged);
    _getUserLocation();
  }

  @override
  void didUpdateWidget(covariant InteractiveSafetyMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.contextSelected != widget.contextSelected) {
      _markerSignature = _signature();
      WidgetsBinding.instance.addPostFrameCallback((_) => _focus());
    }
  }

  @override
  void dispose() {
    _monitor.removeListener(_onMonitorChanged);
    OfflineMode.instance.removeListener(_onOfflineChanged);
    mapController.dispose();
    super.dispose();
  }

  void _onOfflineChanged() {
    if (!mounted) return;
    setState(() {});
    if (OfflineMode.instance.isOffline && userLocation != null && _mapReady) {
      // Kunci pusat radar pada koordinat pengguna terakhir yang berhasil dibaca.
      mapController.move(userLocation!, 16);
    }
  }

  // ───────────────────────── Data kejadian per konteks ─────────────────────────

  List<LatLng> get _hazardPoints {
    switch (widget.contextSelected) {
      case 1:
        return [for (final v in _monitor.volcanoes) v.point];
      case 2:
        return [for (final g in _monitor.groundMovements) g.point];
      default:
        return [for (final q in _monitor.quakes) q.point];
    }
  }

  String _signature() => '${widget.contextSelected}|'
      '${_hazardPoints.map((p) => '${p.latitude},${p.longitude}').join(';')}';

  void _onMonitorChanged() {
    if (!mounted) return;
    final sig = _signature();
    final changed = sig != _markerSignature;
    _markerSignature = sig;
    setState(() {});
    // Kamera hanya dipindah saat himpunan titik berubah, bukan tiap polling.
    if (changed) WidgetsBinding.instance.addPostFrameCallback((_) => _focus());
  }

  // ───────────────────────── Kamera ─────────────────────────

  /// Bingkai pengguna + titik kejadian; tanpa kejadian, fokus ke pengguna.
  void _focus() {
    if (!mounted || !_mapReady) return;
    final points = _hazardPoints;
    final user = userLocation;

    try {
      if (points.isEmpty) {
        if (user != null) mapController.move(user, 15);
        return;
      }
      final all = <LatLng>[if (user != null) user, ...points];
      if (all.length == 1) {
        mapController.move(all.first, 15);
        return;
      }
      mapController.fitCamera(
        CameraFit.coordinates(
          coordinates: all,
          padding: const EdgeInsets.fromLTRB(70, 110, 70, 110),
          maxZoom: 15,
        ),
      );
    } catch (_) {
      // Kamera belum siap; abaikan.
    }
  }

  void _zoomIn() {
    final currentZoom = mapController.camera.zoom;
    mapController.move(
      mapController.camera.center,
      (currentZoom + 1).clamp(3.0, 18.0),
    );
  }

  void _zoomOut() {
    final currentZoom = mapController.camera.zoom;
    mapController.move(
      mapController.camera.center,
      (currentZoom - 1).clamp(3.0, 18.0),
    );
  }

  // ───────────────────────── Lokasi pengguna ─────────────────────────

  /// [recenter] true (tombol "lokasi saya"): selalu pindah ke posisi pengguna.
  Future<void> _getUserLocation({bool recenter = false}) async {
    try {
      final location = await LocationProvider.instance.current(force: recenter);
      if (!mounted) return;

      setState(() {
        userLocation = location;
        selectedLocation = location;
        isLoading = false;
        locationError = null;
      });

      if (recenter || OfflineMode.instance.isOffline) {
        mapController.move(location, 17);
        if (!OfflineMode.instance.isOffline) _monitor.refresh();
      } else {
        _focus();
      }
    } on LocationUnavailable catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        locationError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        locationError = 'Lokasi tidak dapat diambil.';
      });
    }
  }

  // ───────────────────────── Marker ─────────────────────────

  List<Marker> _hazardMarkers() {
    switch (widget.contextSelected) {
      case 1:
        return [
          for (final v in _monitor.volcanoes)
            Marker(
              point: v.point,
              width: HazardPointMarker.size,
              height: HazardPointMarker.size,
              child: HazardPointMarker(
                icon: Icons.landscape_rounded,
                label: 'G. ${v.nama} ${fmtKm(v.distanceKm)}',
              ),
            ),
        ];
      case 2:
        return [
          for (final g in _monitor.groundMovements)
            Marker(
              point: g.point,
              width: HazardPointMarker.size,
              height: HazardPointMarker.size,
              child: HazardPointMarker(
                icon: Icons.terrain_rounded,
                label: 'Gerakan Tanah ${fmtKm(g.distanceKm)}',
              ),
            ),
        ];
      default:
        return [
          for (final q in _monitor.quakes)
            Marker(
              point: q.point,
              width: EpicenterMarker.size,
              height: EpicenterMarker.size,
              child: EpicenterMarker(distanceKm: q.distanceKm),
            ),
        ];
    }
  }

  String _summaryText() {
    final s = _monitor.snapshot;
    if (s == null) return _monitor.error != null ? 'Data tidak tersedia' : 'Memuat data…';

    switch (widget.contextSelected) {
      case 1:
        if (s.gunungApi.isEmpty && s.unavailable.contains('gunung_api')) {
          return 'Data gunung api tidak tersedia';
        }
        return s.gunungApi.isEmpty
            ? 'Tidak ada gunung api berstatus Waspada+'
            : '${s.gunungApi.length} gunung api berstatus Waspada+';
      case 2:
        if (s.gerakanTanah.isEmpty && s.unavailable.contains('gerakan_tanah')) {
          return 'Data gerakan tanah tidak tersedia';
        }
        return s.gerakanTanah.isEmpty
            ? 'Tidak ada gerakan tanah'
            : '${s.gerakanTanah.length} gerakan tanah '
                '(${fmtNum(s.query.groundMovementMaxAgeHours)} jam terakhir)';
      default:
        if (s.gempa.isEmpty && s.unavailable.contains('gempa_bumi')) {
          return 'Data gempa tidak tersedia';
        }
        return s.gempa.isEmpty
            ? 'Tidak ada gempa di sekitar Anda'
            : '${s.gempa.length} gempa (${fmtNum(s.query.quakeMaxAgeHours)} jam terakhir)';
    }
  }

  // ───────────────────────── UI ─────────────────────────

  @override
  Widget build(BuildContext context) {
    final hazardError = _monitor.error;

    return Stack(
      children: [
        FlutterMap(
          mapController: mapController,
          options: MapOptions(
            interactionOptions: InteractionOptions(
              flags: OfflineMode.instance.isOffline
                  ? InteractiveFlag.none
                  : InteractiveFlag.all,
            ),
            initialCenter: const LatLng(-6.914744, 107.609810),
            initialZoom: 15,
            onMapReady: () {
              _mapReady = true;
              _focus();
            },
            onTap: OfflineMode.instance.isOffline ? null : (tapPosition, point) {
              setState(() {
                selectedLocation = point;
                });
                },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.namaaplikasi',
            ),

            MarkerLayer(
              markers: [
                if (userLocation != null)
                  Marker(
                    point: userLocation!,
                    width: UserPositionMarker.size,
                    height: UserPositionMarker.size,
                    child: const UserPositionMarker(),
                  ),

                if (selectedLocation != null && selectedLocation != userLocation)
                  Marker(
                    point: selectedLocation!,
                    width: 45,
                    height: 45,
                    child: const Icon(
                      Icons.location_on,
                      color: Color(0xFF800D1D),
                      size: 45,
                    ),
                  ),

                // TITIK KEJADIAN sesuai konteks (kosong bila aman)
                ..._hazardMarkers(),
              ],
            ),

            RichAttributionWidget(
              attributions: [
                TextSourceAttribution('© OpenStreetMap contributors'),
              ],
            ),
          ],
        ),

        if (OfflineMode.instance.isOffline)
          Positioned(
            top: 15,
            left: 15,
            right: 15,
            child: Material(
              color: const Color(0xFF8D1024),
              borderRadius: BorderRadius.circular(12),
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.wifi_off_rounded, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'OFFLINE MODE • Radar terkunci pada lokasi terakhir. Titik bencana memakai snapshot lokal dan mungkin sudah tidak terbaru.',
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

        if (isLoading)
          const Center(
            child: CircularProgressIndicator(color: Color(0xFF800D1D)),
          ),

        if (locationError != null)
          Positioned(
            top: 15,
            left: 15,
            right: 15,
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  locationError!,
                  style: const TextStyle(color: Color(0xFF800D1D)),
                ),
              ),
            ),
          ),

        if (hazardError != null && locationError == null)
          Positioned(
            top: 15,
            left: 15,
            right: 15,
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  'Data bencana gagal dimuat: $hazardError',
                  style: const TextStyle(color: Color(0xFF800D1D)),
                ),
              ),
            ),
          ),

        // RINGKASAN KONTEKS
        Positioned(
          left: 15,
          bottom: 25,
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: _monitor.loading && _monitor.snapshot == null
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF800D1D),
                      ),
                    )
                  : Text(_summaryText(), style: const TextStyle(fontSize: 12)),
            ),
          ),
        ),

        // ZOOM IN & OUT
        Positioned(
          right: 15,
          bottom: 90,
          child: Column(
            children: [
              FloatingActionButton.small(
                heroTag: 'zoomIn',
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF800D1D),
                elevation: 2,
                onPressed: _zoomIn,
                child: const Icon(Icons.add),
              ),
              const SizedBox(height: 10),
              FloatingActionButton.small(
                heroTag: 'zoomOut',
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF800D1D),
                elevation: 2,
                onPressed: _zoomOut,
                child: const Icon(Icons.remove),
              ),
            ],
          ),
        ),

        // LOKASI SAYA
        Positioned(
          right: 15,
          bottom: 25,
          child: FloatingActionButton.small(
            heroTag: 'currentLocation',
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF800D1D),
            onPressed: () => _getUserLocation(recenter: true),
            child: const Icon(Icons.my_location),
          ),
        ),
      ],
    );
  }
}
