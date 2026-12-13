import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/korelasi_response.dart';
import '../models/titik_pantau.dart';
import '../services/korelasi_api.dart';
import '../services/titik_pantau_storage.dart';
import '../utils/geo_distance.dart';
import '../utils/official_share_formatter.dart';
import '../widgets/geosense_header.dart';

typedef ClipboardWriter = Future<void> Function(String text);

class KeluargaScreen extends StatefulWidget {
  const KeluargaScreen({
    Key? key,
    this.active = true,
    this.api,
    this.korelasi,
    this.onKorelasiLoaded,
    this.storage,
    this.copyToClipboard,
  }) : super(key: key);

  final bool active;
  final KorelasiApi? api;
  final KorelasiResponse? korelasi;
  final ValueChanged<KorelasiResponse>? onKorelasiLoaded;
  final TitikPantauStorage? storage;
  final ClipboardWriter? copyToClipboard;

  @override
  State<KeluargaScreen> createState() => _KeluargaScreenState();
}

class _KeluargaScreenState extends State<KeluargaScreen> {
  static const Color _ink = Color(0xFF21191B);
  static const Color _maroon = Color(0xFF78131F);
  static const Color _muted = Color(0xFF5F5A5D);
  static const Color _border = Color(0xFFE6E2E3);

  late final KorelasiApi _api;
  late final bool _ownsApi;
  late final TitikPantauStorage _storage;
  final TextEditingController _messageController = TextEditingController();

  List<TitikPantau> _watchpoints = <TitikPantau>[];
  bool _isWatchpointsLoading = false;
  bool _hasLoadedWatchpoints = false;
  String? _watchpointsError;

  KorelasiResponse? _korelasi;
  bool _isMagmaLoading = false;
  bool _hasAttemptedMagmaFetch = false;
  String? _magmaError;
  int _magmaRequestGeneration = 0;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? KorelasiApi();
    _ownsApi = widget.api == null;
    _storage = widget.storage ?? TitikPantauStorage();
    _korelasi = widget.korelasi;
    if (widget.active) {
      _loadWatchpoints();
      if (_korelasi == null) {
        _fetchMagmaData();
      }
    }
  }

  @override
  void didUpdateWidget(covariant KeluargaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.korelasi != null && widget.korelasi != oldWidget.korelasi) {
      // The parent Korelasi tab owns the shared response. Ignore any request
      // started by this screen before that response arrived.
      _magmaRequestGeneration++;
      _korelasi = widget.korelasi;
      _magmaError = null;
      _isMagmaLoading = false;
    }
    if (widget.active && !oldWidget.active) {
      if (!_hasLoadedWatchpoints && !_isWatchpointsLoading) {
        _loadWatchpoints();
      }
      if (_korelasi == null && !_hasAttemptedMagmaFetch && !_isMagmaLoading) {
        _fetchMagmaData();
      }
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    if (_ownsApi) {
      _api.close();
    }
    super.dispose();
  }

  static Future<void> _defaultClipboardWriter(String text) {
    return Clipboard.setData(ClipboardData(text: text));
  }

  Future<void> _loadWatchpoints() async {
    setState(() {
      _hasLoadedWatchpoints = true;
      _isWatchpointsLoading = true;
      _watchpointsError = null;
    });
    try {
      final List<TitikPantau> loaded = await _storage.load();
      if (!mounted) return;
      setState(() {
        _watchpoints = loaded;
        _isWatchpointsLoading = false;
      });
    } on TitikPantauStorageException catch (error) {
      if (!mounted) return;
      setState(() {
        _watchpointsError = error.message;
        _isWatchpointsLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _watchpointsError = 'Data titik pantau lokal gagal dimuat.';
        _isWatchpointsLoading = false;
      });
    }
  }

  Future<void> _fetchMagmaData() async {
    final int generation = ++_magmaRequestGeneration;
    setState(() {
      _hasAttemptedMagmaFetch = true;
      _isMagmaLoading = true;
      _magmaError = null;
    });
    try {
      final KorelasiResponse loaded = await _api.fetchKorelasi();
      if (!mounted || generation != _magmaRequestGeneration) return;
      setState(() {
        _korelasi = loaded;
        _isMagmaLoading = false;
        _magmaError = null;
      });
      widget.onKorelasiLoaded?.call(loaded);
    } catch (_) {
      if (!mounted || generation != _magmaRequestGeneration) return;
      setState(() {
        _isMagmaLoading = false;
        _magmaError = 'Data gempa MAGMA gagal dimuat.';
      });
    }
  }

  GempaKorelasi? get _gempa => _korelasi?.data;
  MetadataKorelasi? get _metadata => _korelasi?.metadata;

  bool _hasValidMagmaCoordinates(GempaKorelasi? gempa) {
    if (gempa == null) return false;
    return isValidCoordinates(
      gempa.latitude.toDouble(),
      gempa.longitude.toDouble(),
    );
  }

  Future<void> _openWatchpointForm({TitikPantau? existing}) async {
    if (existing == null &&
        _watchpoints.length >= TitikPantauStorage.maxWatchpoints) {
      _showSnackBar(
        'Maksimal ${TitikPantauStorage.maxWatchpoints} titik pantau dapat disimpan.',
      );
      return;
    }

    final TitikPantau? saved = await showModalBottomSheet<TitikPantau>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (BuildContext sheetContext) {
        return _WatchpointFormSheet(existing: existing);
      },
    );

    if (saved == null || !mounted) return;

    final List<TitikPantau> previous = List<TitikPantau>.from(_watchpoints);
    final List<TitikPantau> updated;
    if (existing == null) {
      updated = <TitikPantau>[..._watchpoints, saved];
    } else {
      updated = _watchpoints
          .map((TitikPantau item) => item.id == existing.id ? saved : item)
          .toList();
    }

    setState(() {
      _watchpoints = updated;
      _watchpointsError = null;
    });

    try {
      await _storage.saveAll(updated);
      if (!mounted) return;
      _showSnackBar(
        existing == null
            ? 'Titik pantau disimpan secara lokal.'
            : 'Titik pantau diperbarui secara lokal.',
      );
    } on TitikPantauStorageException catch (error) {
      if (!mounted) return;
      setState(() => _watchpoints = previous);
      _showSnackBar(error.message);
    } on Exception {
      if (!mounted) return;
      setState(() => _watchpoints = previous);
      _showSnackBar('Gagal menyimpan titik pantau.');
    }
  }

  Future<void> _confirmDeleteWatchpoint(TitikPantau target) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Hapus titik pantau?'),
          content: Text(
            'Titik "${target.nama}" akan dihapus dari penyimpanan lokal perangkat ini.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final List<TitikPantau> previous = List<TitikPantau>.from(_watchpoints);
    final List<TitikPantau> updated = _watchpoints
        .where((TitikPantau item) => item.id != target.id)
        .toList();

    setState(() => _watchpoints = updated);

    try {
      await _storage.saveAll(updated);
      if (!mounted) return;
      _showSnackBar('Titik pantau dihapus.');
    } on Exception {
      if (!mounted) return;
      setState(() => _watchpoints = previous);
      _showSnackBar('Gagal menghapus titik pantau.');
    }
  }

  void _fillQuickMessage(String text) {
    _messageController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  Future<void> _copyOfficialInfo() async {
    final String formatted = formatOfficialShareText(
      personalMessage: _messageController.text,
      gempa: _gempa,
      metadata: _metadata,
    );
    final ClipboardWriter writer =
        widget.copyToClipboard ?? _defaultClipboardWriter;

    try {
      await writer(formatted);
      if (!mounted) return;
      _showSnackBar('Informasi resmi berhasil disalin ke clipboard.');
    } on Exception {
      if (!mounted) return;
      _showSnackBar('Gagal menyalin informasi ke clipboard.');
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final String subtitle = _metadata != null && _metadata!.sumber.isNotEmpty
        ? 'Sumber: ${_metadata!.sumber}'
        : 'Sumber: MAGMA Indonesia, PVMBG';

    return Column(
      children: [
        GeoSenseHeader(subtitle: subtitle),
        Expanded(
          child: RefreshIndicator(
            color: _maroon,
            onRefresh: _fetchMagmaData,
            child: ListView(
              key: const Key('keluarga-scroll'),
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              children: [
                _buildWatchpointsCard(),
                const SizedBox(height: 12),
                _buildOfficialShareCard(),
                const SizedBox(height: 12),
                _buildTriagePlaceholderCard(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWatchpointsCard() {
    final bool canAdd =
        !_isWatchpointsLoading &&
        _watchpoints.length < TitikPantauStorage.maxWatchpoints;
    final bool hasValidGempa = _hasValidMagmaCoordinates(_gempa);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Titik Pantau Keluarga',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tersimpan lokal di perangkat '
                      '(${_watchpoints.length}/${TitikPantauStorage.maxWatchpoints})',
                      style: const TextStyle(
                        color: Color(0xFF777477),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                key: const Key('add-watchpoint-btn'),
                onPressed: canAdd ? () => _openWatchpointForm() : null,
                style: FilledButton.styleFrom(
                  backgroundColor: _ink,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  minimumSize: const Size(0, 36),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: const Text(
                  '+ Tambah Titik',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Jarak dihitung aplikasi (garis lurus)',
            style: TextStyle(
              color: _muted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (!hasValidGempa) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3D6),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE9C46A)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isMagmaLoading
                        ? 'Memuat data gempa MAGMA untuk menghitung jarak...'
                        : 'Jarak belum dapat dihitung karena koordinat gempa MAGMA belum tersedia.',
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                  if (_magmaError != null && !_isMagmaLoading) ...[
                    const SizedBox(height: 4),
                    Text(
                      _magmaError!,
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                  if (!_isMagmaLoading) ...[
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: _fetchMagmaData,
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('Muat ulang data MAGMA'),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (_isWatchpointsLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: CircularProgressIndicator(color: _maroon),
              ),
            )
          else if (_watchpointsError != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F1F1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _watchpointsError!,
                    style: const TextStyle(color: _maroon, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: _loadWatchpoints,
                    child: const Text('Muat ulang'),
                  ),
                ],
              ),
            )
          else if (_watchpoints.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F1F1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                'Belum ada titik pantau tersimpan. Tambahkan hingga 5 lokasi untuk melihat jarak garis lurus terhadap koordinat gempa MAGMA.',
                style: TextStyle(color: _muted, fontSize: 12, height: 1.45),
              ),
            )
          else ...[
            for (int index = 0; index < _watchpoints.length; index++) ...[
              _buildWatchpointItem(_watchpoints[index]),
              if (index != _watchpoints.length - 1) const SizedBox(height: 9),
            ],
            if (_watchpoints.length >= TitikPantauStorage.maxWatchpoints) ...[
              const SizedBox(height: 10),
              const Text(
                'Batas maksimal 5 titik pantau tercapai. Hapus atau edit titik yang ada untuk memperbarui.',
                style: TextStyle(color: _muted, fontSize: 11, height: 1.4),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildWatchpointItem(TitikPantau item) {
    final bool hasValidGempa = _hasValidMagmaCoordinates(_gempa);
    final String distanceText;
    if (hasValidGempa) {
      final double meters = item.distanceTo(
        _gempa!.latitude.toDouble(),
        _gempa!.longitude.toDouble(),
      );
      distanceText =
          'Jarak garis lurus: ${formatDistanceMeters(meters, useDecimalComma: true)}';
    } else if (_isMagmaLoading) {
      distanceText = 'Jarak belum dapat dihitung (memuat data MAGMA)';
    } else {
      distanceText = 'Jarak belum dapat dihitung';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(13, 11, 6, 11),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F1F1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.nama,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  distanceText,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.latitude}, ${item.longitude}',
                  style: const TextStyle(
                    color: Color(0xFF777477),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: Key('edit-watchpoint-${item.id}'),
            tooltip: 'Edit titik pantau',
            onPressed: () => _openWatchpointForm(existing: item),
            icon: const Icon(Icons.edit_outlined, size: 19, color: _ink),
          ),
          IconButton(
            key: Key('delete-watchpoint-${item.id}'),
            tooltip: 'Hapus titik pantau',
            onPressed: () => _confirmDeleteWatchpoint(item),
            icon: const Icon(Icons.delete_outline, size: 19, color: _maroon),
          ),
        ],
      ),
    );
  }

  Widget _buildOfficialShareCard() {
    final GempaKorelasi? gempa = _gempa;
    final MetadataKorelasi? metadata = _metadata;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Info Resmi untuk Dibagikan',
            style: TextStyle(
              color: _ink,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Gabungan ringkasan data gempa MAGMA Indonesia, PVMBG dan pesan pribadi opsional untuk dibagikan.',
            style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF2F1F1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: gempa != null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        gempa.judul,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Magnitudo ${gempa.magnitude} • Kedalaman ${gempa.kedalaman} km',
                        style: const TextStyle(color: _ink, fontSize: 12),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${gempa.localDateTime} ${gempa.timeZone} • ${gempa.lokasi}',
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Sumber: ${metadata != null && metadata.sumber.trim().isNotEmpty ? metadata.sumber : 'Belum tersedia'}',
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Waktu pengambilan: '
                        '${metadata != null && metadata.fetchedAt.trim().isNotEmpty ? _formatLocalDateTime(metadata.fetchedAt) : 'Belum diketahui'}',
                        style: const TextStyle(color: _muted, fontSize: 11),
                      ),
                    ],
                  )
                : Text(
                    _isMagmaLoading
                        ? 'Memuat data gempa MAGMA...'
                        : 'Data gempa MAGMA belum tersedia saat ini. Teks yang disalin akan mencantumkan bahwa data MAGMA belum tersedia.',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('official-share-message-field'),
            controller: _messageController,
            minLines: 2,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Pesan pribadi (opsional)',
              hintText: 'Contoh: Saya di rumah bersama keluarga.',
              filled: true,
              fillColor: const Color(0xFFF7F6F6),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _border),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                key: const Key('quick-message-aman'),
                onPressed: () => _fillQuickMessage('Saya aman'),
                child: const Text('Saya aman'),
              ),
              OutlinedButton(
                key: const Key('quick-message-bantuan'),
                onPressed: () => _fillQuickMessage('Butuh bantuan'),
                child: const Text('Butuh bantuan'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Tombol cepat hanya mengisi kolom pesan pribadi dan tidak mengirim status ke server.',
            style: TextStyle(color: Color(0xFF777477), fontSize: 11),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              key: const Key('copy-official-info-btn'),
              onPressed: _copyOfficialInfo,
              style: FilledButton.styleFrom(
                backgroundColor: _ink,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Salin'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTriagePlaceholderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Triase dan Mode Relawan — Segera Hadir',
            style: TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Bagian ini bersifat informatif dan belum tersedia pada versi ini.',
            style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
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

class _WatchpointFormSheet extends StatefulWidget {
  const _WatchpointFormSheet({this.existing});

  final TitikPantau? existing;

  @override
  State<_WatchpointFormSheet> createState() => _WatchpointFormSheetState();
}

class _WatchpointFormSheetState extends State<_WatchpointFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _latController;
  late final TextEditingController _lonController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.nama ?? '');
    _latController = TextEditingController(
      text: widget.existing?.latitude.toString() ?? '',
    );
    _lonController = TextEditingController(
      text: widget.existing?.longitude.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _latController.dispose();
    _lonController.dispose();
    super.dispose();
  }

  double? _parseCoordinate(String? raw) {
    if (raw == null) return null;
    final String normalized = raw.trim().replaceAll(',', '.');
    return double.tryParse(normalized);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final double latitude = _parseCoordinate(_latController.text)!;
    final double longitude = _parseCoordinate(_lonController.text)!;
    final String id =
        widget.existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString();

    Navigator.of(context).pop(
      TitikPantau(
        id: id,
        nama: _nameController.text.trim(),
        latitude: latitude,
        longitude: longitude,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isEdit = widget.existing != null;
    final double bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEdit ? 'Edit Titik Pantau' : 'Tambah Titik Pantau',
                style: const TextStyle(
                  color: Color(0xFF21191B),
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Disimpan hanya secara lokal di perangkat ini.',
                style: TextStyle(color: Color(0xFF5F5A5D), fontSize: 12),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('watchpoint-name-field'),
                controller: _nameController,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'Nama titik',
                  hintText: 'Contoh: Rumah Orang Tua',
                  border: OutlineInputBorder(),
                ),
                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama titik wajib diisi.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                key: const Key('watchpoint-lat-field'),
                controller: _latController,
                keyboardType: const TextInputType.numberWithOptions(
                  signed: true,
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Latitude',
                  hintText: 'Contoh: -6.9175',
                  border: OutlineInputBorder(),
                ),
                validator: (String? value) {
                  final double? parsed = _parseCoordinate(value);
                  if (!isValidLatitude(parsed)) {
                    return 'Latitude harus berupa angka antara -90 dan 90.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                key: const Key('watchpoint-lon-field'),
                controller: _lonController,
                keyboardType: const TextInputType.numberWithOptions(
                  signed: true,
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Longitude',
                  hintText: 'Contoh: 107.6191',
                  border: OutlineInputBorder(),
                ),
                validator: (String? value) {
                  final double? parsed = _parseCoordinate(value);
                  if (!isValidLongitude(parsed)) {
                    return 'Longitude harus berupa angka antara -180 dan 180.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      key: const Key('save-watchpoint-btn'),
                      onPressed: _submit,
                      child: const Text('Simpan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
