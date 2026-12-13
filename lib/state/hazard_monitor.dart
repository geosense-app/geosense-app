import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:geosense_korelasi/models/disaster_alert.dart';
import 'package:geosense_korelasi/models/geohazard_models.dart';
import 'package:geosense_korelasi/models/hazard_guidance.dart';
import 'package:geosense_korelasi/services/geohazard_service.dart';
import 'package:geosense_korelasi/services/offline_snapshot_store.dart';
import 'package:geosense_korelasi/services/hazard_seen_store.dart';
import 'package:geosense_korelasi/services/location_provider.dart';
import 'package:geosense_korelasi/state/offline_mode.dart';

/// Sumber kebenaran tunggal untuk data bencana di sisi UI: polling ke backend,
/// state peta/kartu Radar, tombol Guard Alert, dan pilihan posisi gempa.
///
/// Polling hanya berjalan saat aplikasi di foreground. Saat di background,
/// service Android (lihat background_monitor.dart) yang memeriksa & menotifikasi.
class HazardMonitor extends ChangeNotifier {
  HazardMonitor._();
  static final HazardMonitor instance = HazardMonitor._();

  /// Backend men-cache data MAGMA; 60 detik jauh di atas batas minimum 3 detik.
  static const Duration pollInterval = Duration(seconds: 60);

  final GeohazardService _service = GeohazardService();

  Timer? _timer;
  bool _running = false;
  bool _fetching = false;
  bool _openPending = false;
  int? _handledNotifiedAt;

  GeohazardSnapshot? snapshot;
  bool loading = false;
  String? error;
  DateTime? lastUpdated;
  LatLng? userLocation;

  /// 0 = belum dipilih, 1 = di dalam ruangan, 2 = di luar ruangan.
  /// Hanya dipilih lewat Guard Alert dan hanya relevan untuk gempa non-tsunami.
  int quakePosition = 0;

  /// Dipanggil saat Guard Alert harus dibuka otomatis (kejadian baru / tap notifikasi).
  VoidCallback? onAutoOpen;

  /// Muat snapshot dan koordinat terakhir sebelum UI tampil. Tidak mengakses jaringan.
  Future<void> restoreOfflineData() async {
    try {
      final cached = await GeohazardService.loadOfflineSnapshot();
      final cachedAt = await OfflineSnapshotStore.instance.savedAt();
      final location = await LocationProvider.instance.lastKnown();
      if (cached != null) {
        snapshot = cached;
        lastUpdated = cachedAt ?? cached.generatedAt;
      }
      if (location != null) userLocation = location;
      notifyListeners();
    } catch (_) {
      // Aplikasi tetap dapat berjalan walau cache lokal tidak dapat dibaca.
    }
  }

  // ───────────────────────── Siklus polling ─────────────────────────

  void start() {
    if (OfflineMode.instance.isOffline) return;
    if (_running) {
      if (_isStale) refresh();
      return;
    }
    _running = true;
    refresh();
    _timer = Timer.periodic(pollInterval, (_) => refresh());
  }

  void stop() {
    _running = false;
    _timer?.cancel();
    _timer = null;
  }

  bool get _isStale =>
      lastUpdated == null ||
      DateTime.now().difference(lastUpdated!) > const Duration(seconds: 30);

  Future<void> refresh({bool forceLocation = false}) async {
    if (OfflineMode.instance.isOffline || _fetching) return;
    _fetching = true;
    loading = true;
    notifyListeners();

    try {
      final pos = await LocationProvider.instance.current(force: forceLocation);
      userLocation = pos;
      final fresh = await _service.fetchNearby(pos);
      _apply(fresh);
      error = null;
      lastUpdated = DateTime.now();
    } on LocationUnavailable catch (e) {
      error = e.message;
    } on GeohazardException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Data bencana gagal dimuat.';
    } finally {
      loading = false;
      _fetching = false;
      notifyListeners();
    }

    if (snapshot != null) await _afterData();
  }

  void _apply(GeohazardSnapshot next) {
    final prev = snapshot;

    // Sumber yang gagal dimuat dikirim kosong oleh backend ("kosong" != "aman"):
    // pertahankan data terakhir agar tombol Guard Alert tidak mati keliru.
    var merged = next;
    if (prev != null) {
      merged = next.copyWith(
        gempa: next.unavailable.contains('gempa_bumi') ? prev.gempa : null,
        gerakanTanah:
            next.unavailable.contains('gerakan_tanah') ? prev.gerakanTanah : null,
        gunungApi: next.unavailable.contains('gunung_api') ? prev.gunungApi : null,
      );
    }

    // Gempa baru / gempa sudah tidak ada -> pilihan posisi lama tidak berlaku lagi.
    final oldKeys = {for (final q in prev?.gempa ?? const <NearbyEarthquake>[]) q.dedupeKey};
    final newKeys = {for (final q in merged.gempa) q.dedupeKey};
    if (newKeys.isEmpty || newKeys.difference(oldKeys).isNotEmpty) {
      quakePosition = 0;
    }

    snapshot = merged;
  }

  Future<void> _afterData() async {
    final s = snapshot!;

    final events = s.events;
    final fresh = await HazardSeenStore.filterNew(events.map((e) => e.key));
    // Perbarui cap waktu semua kejadian aktif agar yang berlangsung lama
    // (mis. gunung api berstatus Waspada) tidak diumumkan ulang setelah TTL.
    await HazardSeenStore.markSeen(events.map((e) => e.key));
    if (fresh.isNotEmpty) {
      onAutoOpen?.call();
      _openPending = false;
      return;
    }

    // Service background sudah menotifikasi (kejadian ditandai "terlihat" olehnya) tetapi
    // pengguna belum melihat halaman Guard Alert: buka sekarang.
    final notifiedAt = await HazardSeenStore.lastNotifiedAt();
    if (notifiedAt != null && notifiedAt != _handledNotifiedAt) {
      _handledNotifiedAt = notifiedAt;
      final age = DateTime.now().millisecondsSinceEpoch - notifiedAt;
      if (s.hasAlert && age < const Duration(minutes: 15).inMilliseconds) {
        _openPending = false;
        onAutoOpen?.call();
        return;
      }
    }

    if (_openPending) {
      _openPending = false;
      if (s.hasAlert) onAutoOpen?.call();
    }
  }

  /// Dipanggil saat pengguna mengetuk notifikasi: buka Guard Alert begitu data siap.
  void requestOpen() {
    if (snapshot != null && snapshot!.hasAlert && !_isStale) {
      onAutoOpen?.call();
      return;
    }
    _openPending = true;
    refresh();
  }

  void setQuakePosition(int value) {
    if (quakePosition == value) return;
    quakePosition = value;
    notifyListeners();
  }

  // ───────────────────────── Turunan data ─────────────────────────

  List<NearbyEarthquake> get quakes => snapshot?.gempa ?? const [];
  List<NearbyVolcano> get volcanoes => snapshot?.gunungApi ?? const [];
  List<NearbyGroundMovement> get groundMovements => snapshot?.gerakanTanah ?? const [];

  /// Tombol Guard Alert aktif hanya bila ada kejadian.
  bool get hasAlert => snapshot?.hasAlert ?? false;
  bool get tsunami => snapshot?.tsunami ?? false;

  /// Daftar peringatan untuk halaman Guard Alert, yang paling darurat di depan.
  List<DisasterAlert> get alerts {
    final s = snapshot;
    if (s == null) return const [];
    final out = <DisasterAlert>[];

    final q = s.primaryQuake;
    if (q != null) {
      out.add(DisasterAlert.fromQuake(
        q,
        position: quakePosition,
        otherCount: s.gempa.length - 1,
      ));
    }
    for (final v in s.gunungApi.take(3)) {
      out.add(DisasterAlert.fromVolcano(v));
    }
    final g = s.primaryGroundMovement;
    if (g != null) {
      out.add(DisasterAlert.fromGroundMovement(g, otherCount: s.gerakanTanah.length - 1));
    }

    out.sort((a, b) => b.score.compareTo(a.score));
    return out;
  }

  /// 0 = gempa (termasuk tsunami), 1 = gunung api, 2 = gerakan tanah.
  HazardGuidance guidanceFor(int context) {
    switch (context) {
      case 1:
        return HazardGuidance.volcano(snapshot, error: error);
      case 2:
        return HazardGuidance.groundMovement(snapshot, error: error);
      default:
        return HazardGuidance.quake(snapshot, position: quakePosition, error: error);
    }
  }
}
