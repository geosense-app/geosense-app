import 'package:material_ui/material_ui.dart';

import '../models/panduan.dart';
import '../models/titik_kumpul.dart';
import '../services/location_service.dart';
import '../services/panduan_repository.dart';
import '../services/titik_kumpul_api.dart';
import '../widgets/attribution_footer.dart';

// Displays only the bundled, source-attributed guide content and OSM results.
class PanduanScreen extends StatefulWidget {
  const PanduanScreen({
    Key? key,
    this.active = true,
    this.repository,
    this.titikKumpulApi,
    this.locationService,
  }) : super(key: key);

  final bool active;
  final PanduanRepository? repository;
  final TitikKumpulApi? titikKumpulApi;
  final LocationService? locationService;

  @override
  State<PanduanScreen> createState() => _PanduanScreenState();
}

class _PanduanScreenState extends State<PanduanScreen> {
  late final PanduanRepository _repository;
  late final TitikKumpulApi _titikKumpulApi;
  late final LocationService _locationService;
  late final bool _ownsApi;

  List<PanduanSkenario> _scenarios = [];
  PanduanSkenario? _selectedScenario;
  String? _guideError;
  bool _guideLoading = true;

  List<TitikKumpul> _assemblyPoints = [];
  UserCoordinates? _coordinates;
  String? _locationError;
  bool _locationUnavailable = false;
  bool _locationLoading = false;
  bool _nearbySearchCompleted = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? PanduanRepository();
    _titikKumpulApi = widget.titikKumpulApi ?? TitikKumpulApi();
    _locationService = widget.locationService ?? LocationService();
    _ownsApi = widget.titikKumpulApi == null;
    _loadGuide();
  }

  @override
  void dispose() {
    if (_ownsApi) {
      _titikKumpulApi.close();
    }
    super.dispose();
  }

  Future<void> _loadGuide() async {
    setState(() {
      _guideLoading = true;
      _guideError = null;
    });
    try {
      final List<PanduanSkenario> scenarios = await _repository.load();
      if (!mounted) return;
      setState(() {
        _scenarios = scenarios;
        _selectedScenario = scenarios.first;
      });
    } on PanduanDataException catch (error) {
      if (!mounted) return;
      setState(() => _guideError = error.message);
    } finally {
      if (mounted) {
        setState(() => _guideLoading = false);
      }
    }
  }

  Future<void> _findAssemblyPoints() async {
    if (_locationLoading) return;
    setState(() {
      _locationLoading = true;
      _locationError = null;
      _locationUnavailable = false;
      _nearbySearchCompleted = false;
      _coordinates = null;
      _assemblyPoints = [];
    });

    try {
      final UserCoordinates? coordinates =
          await _locationService.currentCoordinates();
      if (!mounted) return;
      if (coordinates == null) {
        setState(() => _locationUnavailable = true);
        return;
      }
      final List<TitikKumpul> points = await _titikKumpulApi.fetch(
        latitude: coordinates.latitude,
        longitude: coordinates.longitude,
        radiusMeters: 5000,
      );
      if (!mounted) return;
      setState(() {
        _coordinates = coordinates;
        _assemblyPoints = points;
        _nearbySearchCompleted = true;
      });
    } on Exception {
      if (!mounted) return;
      setState(() {
        _locationError = 'Titik kumpul tidak dapat dimuat. Coba lagi.';
      });
    } finally {
      if (mounted) {
        setState(() => _locationLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: !widget.active
                ? const SizedBox.shrink()
                : _guideLoading
                    ? const Center(
                        child: Text(
                          'Memuat panduan...',
                          style: TextStyle(
                            color: Color(0xFF5F595B),
                            fontSize: 13,
                          ),
                        ),
                      )
                    : _guideError != null
                        ? _buildGuideError()
                        : _buildGuideContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFF701E2A),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.menu_book_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 11),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'GEOSENSE',
                  style: TextStyle(
                    color: Color(0xFF21191B),
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Panduan berbasis sumber',
                  style: TextStyle(
                    color: Color(0xFF706A6C),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuideError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFF701E2A),
              size: 38,
            ),
            const SizedBox(height: 12),
            Text(
              _guideError!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF352D2F),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: _loadGuide,
                child: const Text('Coba lagi'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuideContent() {
    final PanduanSkenario scenario = _selectedScenario!;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double contentWidth =
            constraints.maxWidth > 600 ? 430 : constraints.maxWidth;
        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: contentWidth,
            child: ListView(
              key: const Key('panduan-scroll'),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              children: [
                _buildIntroCard(),
                const SizedBox(height: 12),
                _buildScenarioChooser(contentWidth - 32),
                const SizedBox(height: 12),
                _buildScenarioCard(scenario),
                const SizedBox(height: 10),
                AttributionFooter(scenario: scenario),
                const SizedBox(height: 14),
                _buildAssemblyPointsCard(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildIntroCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF191719),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFDAF3FF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'PANDUAN OFFLINE',
              style: TextStyle(
                color: Color(0xFF22617F),
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 13),
          const Text(
            'Panduan Situasi',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pilih skenario untuk membaca teks dari sumber yang dicantumkan.',
            style: TextStyle(
              color: Color(0xFFD8D4D5),
              fontSize: 13,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScenarioChooser(double availableWidth) {
    const double gap = 8;
    final double chipWidth = (availableWidth - gap) / 2;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pilih skenario',
            style: TextStyle(
              color: Color(0xFF31292B),
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: gap,
            runSpacing: 8,
            children: _scenarios.map((PanduanSkenario scenario) {
              final bool selected = scenario.id == _selectedScenario?.id;
              return SizedBox(
                width: chipWidth,
                child: ChoiceChip(
                  selected: selected,
                  onSelected: (_) =>
                      setState(() => _selectedScenario = scenario),
                  label: SizedBox(
                    width: chipWidth - 42,
                    child: Text(
                      scenario.judul,
                      maxLines: 2,
                      softWrap: true,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color:
                            selected ? Colors.white : const Color(0xFF332B2D),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  backgroundColor: const Color(0xFFF3F1F1),
                  selectedColor: const Color(0xFF701E2A),
                  side: BorderSide(
                    color: selected
                        ? const Color(0xFF701E2A)
                        : const Color(0xFFE9E6E7),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  showCheckmark: false,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildScenarioCard(PanduanSkenario scenario) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  scenario.judul,
                  style: const TextStyle(
                    color: Color(0xFF251E20),
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                constraints: const BoxConstraints(maxWidth: 105),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFDAF3FF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  scenario.badge,
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF22617F),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (int index = 0; index < scenario.langkah.length; index++) ...[
            _buildStepCard(scenario.langkah[index]),
            if (index != scenario.langkah.length - 1) const SizedBox(height: 9),
          ],
        ],
      ),
    );
  }

  Widget _buildStepCard(LangkahPanduan step) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F1F1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFDAF3FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              step.urutan.toString().padLeft(2, '0'),
              style: const TextStyle(
                color: Color(0xFF22617F),
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.judul,
                  softWrap: true,
                  style: const TextStyle(
                    color: Color(0xFF292325),
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  step.teks,
                  softWrap: true,
                  style: const TextStyle(
                    color: Color(0xFF5F595B),
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssemblyPointsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Titik kumpul terdekat',
            style: TextStyle(
              color: Color(0xFF251E20),
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Menurut OpenStreetMap, verifikasi di lokasi',
            style: TextStyle(
              color: Color(0xFF5F595B),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 12),
          if (_locationLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(8),
                child: CircularProgressIndicator(
                  color: Color(0xFF701E2A),
                ),
              ),
            )
          else if (_locationUnavailable)
            const Text(
              'Lokasi tidak tersedia. Jarak tidak ditampilkan.',
              style: TextStyle(color: Color(0xFF5F595B), fontSize: 12),
            )
          else if (_locationError != null)
            Text(
              _locationError!,
              style: const TextStyle(color: Color(0xFF701E2A), fontSize: 12),
            )
          else if (_nearbySearchCompleted && _assemblyPoints.isEmpty)
            const Text(
              'Belum ada titik kumpul tercatat di OpenStreetMap di sekitarmu.',
              softWrap: true,
              style: TextStyle(
                color: Color(0xFF383234),
                fontSize: 13,
                height: 1.4,
              ),
            )
          else if (_nearbySearchCompleted)
            for (int index = 0; index < _assemblyPoints.length; index++) ...[
              _buildAssemblyPointRow(_assemblyPoints[index]),
              if (index != _assemblyPoints.length - 1)
                const Divider(height: 18),
            ]
          else
            const Text(
              'Aktifkan lokasi untuk mencari data OpenStreetMap di sekitar.',
              softWrap: true,
              style: TextStyle(
                color: Color(0xFF5F595B),
                fontSize: 12,
                height: 1.4,
              ),
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _locationLoading ? null : _findAssemblyPoints,
              icon: const Icon(Icons.location_searching_rounded, size: 18),
              label: Text(_nearbySearchCompleted
                  ? 'Perbarui lokasi'
                  : 'Cari di sekitar'),
            ),
          ),
          const SizedBox(height: 9),
          const Text(
            '© OpenStreetMap contributors (ODbL)',
            style: TextStyle(
              color: Color(0xFF706A6C),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssemblyPointRow(TitikKumpul point) {
    final UserCoordinates? coordinates = _coordinates;
    final double? distance = coordinates == null
        ? null
        : point.distanceFrom(coordinates.latitude, coordinates.longitude);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.place_outlined,
            color: Color(0xFF701E2A),
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  point.nama?.isNotEmpty == true
                      ? point.nama!
                      : 'Nama tidak tercatat',
                  softWrap: true,
                  style: const TextStyle(
                    color: Color(0xFF30292B),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (distance != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    distance < 1000
                        ? '${distance.round()} m'
                        : '${(distance / 1000).toStringAsFixed(1)} km',
                    style: const TextStyle(
                      color: Color(0xFF625C5E),
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
