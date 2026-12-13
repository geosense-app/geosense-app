import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/korelasi_response.dart';
import '../services/korelasi_api.dart';
import '../services/location_service.dart';
import '../widgets/kartu_curah_hujan.dart';
import '../widgets/kartu_gempa.dart';

class KorelasiScreen extends StatefulWidget {
  const KorelasiScreen({Key? key, this.api, this.locationService})
    : super(key: key);

  final KorelasiApi? api;
  final LocationService? locationService;

  @override
  State<KorelasiScreen> createState() => _KorelasiScreenState();
}

class _KorelasiScreenState extends State<KorelasiScreen>
    with WidgetsBindingObserver {
  static const Color _ink = Color(0xFF21191B);
  static const Color _maroon = Color(0xFF78131F);
  static const String _defaultSource = 'MAGMA Indonesia, PVMBG';
  static const String _defaultDisclaimer =
      'Aplikasi ini bukan kanal peringatan resmi PVMBG';

  late final KorelasiApi _api;
  late final LocationService _locationService;
  GempaKorelasi? _gempa;
  MetadataKorelasi? _metadata;
  CurahHujanKorelasi? _curahHujan;
  LocationAccessResult? _locationAccess;
  String? _earthquakeError;
  String? _rainError;
  bool _isEarthquakeLoading = true;
  bool _isRainLoading = true;
  bool _isLocationLoading = true;
  bool _earthquakeStale = false;
  bool _rainStale = false;
  bool _settingsPending = false;
  int _requestGeneration = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _api = widget.api ?? KorelasiApi();
    _locationService = widget.locationService ?? LocationService();
    _requestLocationAndFetch();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _api.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _settingsPending) {
      _settingsPending = false;
      _requestLocationAndFetch();
    }
  }

  Future<void> _requestLocationAndFetch() async {
    setState(() {
      _isLocationLoading = true;
      _isEarthquakeLoading = _gempa == null;
      _isRainLoading = _curahHujan?.nilai == null;
      _earthquakeError = null;
      _rainError = null;
    });

    LocationAccessResult result;
    String? locationError;
    try {
      result = await _locationService.requestForegroundCoordinates();
    } on Exception {
      result = const LocationAccessResult(
        status: LocationAccessStatus.unavailable,
      );
      locationError = 'Lokasi tidak dapat diakses.';
    }
    if (!mounted) return;

    setState(() {
      _locationAccess = result;
      _isLocationLoading = false;
    });
    await _fetchKorelasi(result.coordinates, locationError: locationError);
  }

  Future<void> _fetchKorelasi(
    UserCoordinates? coordinates, {
    String? locationError,
  }) async {
    final int requestGeneration = ++_requestGeneration;
    setState(() {
      _isEarthquakeLoading = _gempa == null;
      _isRainLoading = _curahHujan?.nilai == null;
      _earthquakeError = null;
      _rainError = locationError;
    });

    try {
      final KorelasiResponse loaded = await _api.fetchKorelasi(
        lat: coordinates == null
            ? null
            : _roundCoordinate(coordinates.latitude),
        lon: coordinates == null
            ? null
            : _roundCoordinate(coordinates.longitude),
      );
      if (!mounted || requestGeneration != _requestGeneration) return;

      setState(() {
        _gempa = loaded.data;
        _metadata = loaded.metadata;
        _earthquakeStale = loaded.metadata.stale;
        _earthquakeError = null;
        _isEarthquakeLoading = false;

        final CurahHujanKorelasi rain = loaded.curahHujan;
        if (coordinates == null) {
          _curahHujan = rain;
          _rainStale = false;
          _rainError = null;
        } else if (rain.nilai != null) {
          _curahHujan = rain;
          _rainStale = false;
          _rainError = null;
        } else if (_curahHujan?.nilai != null) {
          _rainStale = true;
          _rainError = rain.keterangan;
        } else {
          _curahHujan = rain;
          _rainStale = false;
          _rainError = rain.keterangan;
        }
        _isRainLoading = false;
      });
    } on Exception {
      if (!mounted || requestGeneration != _requestGeneration) return;
      setState(() {
        _earthquakeError = 'Data gempa gagal dimuat.';
        _earthquakeStale = _gempa != null;
        _isEarthquakeLoading = false;

        if (coordinates != null && _curahHujan?.nilai != null) {
          _rainStale = true;
          _rainError = 'Data curah hujan gagal diperbarui.';
        } else {
          _curahHujan = null;
          _rainStale = false;
          _rainError = locationError ?? 'Data curah hujan gagal dimuat.';
        }
        _isRainLoading = false;
      });
    }
  }

  double _roundCoordinate(double value) => (value * 100).round() / 100;

  Future<void> _requestLocation() async {
    final LocationAccessStatus? status = _locationAccess?.status;
    if (status == LocationAccessStatus.permissionDeniedForever) {
      _settingsPending = true;
      if (!await _locationService.openAppSettings()) {
        _settingsPending = false;
        _showLocationSettingsError();
      }
      return;
    }
    if (status == LocationAccessStatus.serviceDisabled) {
      _settingsPending = true;
      if (!await _locationService.openLocationSettings()) {
        _settingsPending = false;
        _showLocationSettingsError();
      }
      return;
    }
    await _requestLocationAndFetch();
  }

  void _showLocationSettingsError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pengaturan lokasi tidak dapat dibuka.')),
    );
  }

  Future<void> _openSource(String sourceUrl, String sourceName) async {
    final Uri? uri = Uri.tryParse(sourceUrl);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        !const <String>{'http', 'https'}.contains(uri.scheme)) {
      _showLinkError(sourceName);
      return;
    }

    try {
      final bool opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened) _showLinkError(sourceName);
    } on PlatformException {
      _showLinkError(sourceName);
    }
  }

  void _showLinkError(String sourceName) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Tautan $sourceName tidak dapat dibuka.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildHeader(),
        Expanded(child: _buildContent()),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(18, 12, 16, 14),
      child: Row(
        children: [
          Image.asset(
            'assets/images/logo.png',
            width: 40,
            height: 40,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'GEOSENSE',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Sumber: ${_metadata?.sumber ?? _defaultSource}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF777477),
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _ink,
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Faktor Lingkungan Sekitar',
            style: TextStyle(
              color: Colors.white,
              fontSize: 23,
              height: 1.15,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Data dari sumber berbeda ditampilkan terpisah, tanpa penilaian risiko.',
            style: TextStyle(
              color: Color(0xFFE0DADC),
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return RefreshIndicator(
      color: _maroon,
      onRefresh: _requestLocationAndFetch,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
        children: [
          _buildHero(),
          const SizedBox(height: 16),
          if (_earthquakeStale && _metadata != null) ...[
            _buildStaleBanner(_metadata!),
            const SizedBox(height: 12),
          ],
          _buildEarthquakeCard(),
          const SizedBox(height: 12),
          _buildStaticCard('Gerakan tanah'),
          const SizedBox(height: 12),
          _buildStaticCard('Kemiringan lereng'),
          const SizedBox(height: 12),
          KartuCurahHujan(
            data: _curahHujan,
            isLoading: _isRainLoading || _isLocationLoading,
            errorMessage: _rainError,
            isStale: _rainStale,
            locationStatus: _locationAccess?.status,
            onRequestLocation: _requestLocation,
            onOpenSource: _curahHujan == null
                ? () {}
                : () => _openSource(_curahHujan!.sumberUrl, 'Open-Meteo'),
          ),
          const SizedBox(height: 12),
          _buildFooter(_metadata),
        ],
      ),
    );
  }

  Widget _buildEarthquakeCard() {
    if (_gempa != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KartuGempa(
            gempa: _gempa!,
            onOpenSource: () => _openSource(_gempa!.sumberUrl, 'MAGMA'),
          ),
          if (_earthquakeError != null) ...[
            const SizedBox(height: 6),
            Text(
              _earthquakeError!,
              style: const TextStyle(color: Color(0xFF666166), fontSize: 12),
            ),
          ],
        ],
      );
    }
    if (_isEarthquakeLoading) {
      return Container(
        height: 140,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
        ),
        child: const Center(child: CircularProgressIndicator(color: _maroon)),
      );
    }
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, color: _maroon, size: 34),
          const SizedBox(height: 9),
          Text(
            _earthquakeError ?? 'Data gempa tidak dapat dimuat.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: _ink, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: _requestLocationAndFetch,
            child: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }

  Widget _buildStaticCard(String title) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE6E2E3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF21191B),
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Belum tersedia di versi ini',
            style: TextStyle(
              color: Color(0xFF666166),
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStaleBanner(MetadataKorelasi metadata) {
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 12, 8, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3D6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE9C46A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Data terakhir diperbarui: ${_formatLocalDateTime(metadata.fetchedAt)}',
            style: const TextStyle(fontSize: 12, height: 1.4),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _requestLocationAndFetch,
              child: const Text('Coba lagi'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(MetadataKorelasi? metadata) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE6E2E3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sumber: ${metadata?.sumber ?? _defaultSource}',
            style: const TextStyle(
              color: _ink,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (metadata != null) ...[
            const SizedBox(height: 5),
            Text(
              'Diambil: ${_formatLocalDateTime(metadata.fetchedAt)}',
              style: const TextStyle(color: Color(0xFF666166), fontSize: 11),
            ),
          ],
          const SizedBox(height: 7),
          Text(
            metadata?.disclaimer ?? _defaultDisclaimer,
            style: const TextStyle(
              color: Color(0xFF666166),
              fontSize: 11,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  String _formatLocalDateTime(String value) {
    final DateTime? parsed = DateTime.tryParse(value);
    if (parsed == null) return value;
    final DateTime local = parsed.toLocal();
    String twoDigits(int number) => number.toString().padLeft(2, '0');
    return '${twoDigits(local.day)}-${twoDigits(local.month)}-${local.year} '
        '${twoDigits(local.hour)}:${twoDigits(local.minute)}:${twoDigits(local.second)}';
  }
}
