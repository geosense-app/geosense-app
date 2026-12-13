import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geosense_korelasi/config/api_config.dart';
import 'package:geosense_korelasi/services/geohazard_service.dart';
import 'package:geosense_korelasi/services/hazard_notifier.dart';
import 'package:geosense_korelasi/services/hazard_seen_store.dart';
import 'package:geosense_korelasi/services/location_provider.dart';
import 'package:geosense_korelasi/state/offline_mode.dart';

/// Pemantauan saat aplikasi di background / ditutup (Android saja):
/// foreground service + polling ke backend + notifikasi lokal. Tanpa FCM.
///
/// Interval 2 menit: jauh di atas batas 3 detik dan sejalan dengan cache backend,
/// sekaligus hemat baterai. Tidak ada Secret Key di sini; hanya memanggil backend.
class BackgroundMonitor {
  BackgroundMonitor._();

  static const Duration interval = Duration(minutes: 2);

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> configure() async {
    if (!supported) return;
    await HazardNotifier.instance.init(); // channel harus ada sebelum service dikonfigurasi

    await FlutterBackgroundService().configure(
      androidConfiguration: AndroidConfiguration(
        onStart: hazardServiceOnStart,
        autoStart: false, // dimulai manual setelah izin lokasi/notifikasi ada
        autoStartOnBoot: true,
        isForegroundMode: true,
        notificationChannelId: HazardNotifier.monitorChannelId,
        initialNotificationTitle: 'GEOSENSE memantau bencana',
        initialNotificationContent: 'Menyiapkan pemantauan…',
        foregroundServiceNotificationId: HazardNotifier.monitorNotificationId,
        foregroundServiceTypes: [AndroidForegroundType.location],
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: hazardServiceOnStart,
        onBackground: (_) async => true,
      ),
    );
  }

  static Future<void> start() async {
    if (!supported || OfflineMode.instance.isOffline) return;
    try {
      final service = FlutterBackgroundService();
      if (!await service.isRunning()) await service.startService();
    } catch (e) {
      debugPrint('Service pemantauan gagal dimulai: $e');
    }
  }

  /// Hentikan pemantauan jaringan ketika pengguna mengaktifkan Offline Mode.
  static Future<void> stop() async {
    if (!supported) return;
    try {
      final service = FlutterBackgroundService();
      if (await service.isRunning()) {
        service.invoke('stop');
      }
    } catch (e) {
      debugPrint('Service pemantauan gagal dihentikan: $e');
    }
  }

  /// Beri tahu service apakah UI sedang di foreground (jika ya, service tidak menotifikasi
  /// karena UI sendiri yang langsung membuka Guard Alert).
  static void setUiForeground(bool foreground) {
    if (!supported) return;
    FlutterBackgroundService().invoke('ui_state', {'foreground': foreground});
  }
}

@pragma('vm:entry-point')
Future<void> hazardServiceOnStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  await ApiConfig.ensureLoaded(); // isolate ini punya dotenv sendiri
  await HazardNotifier.instance.init();

  var uiForeground = false;
  var running = false;
  final api = GeohazardService();

  service.on('ui_state').listen((e) => uiForeground = e?['foreground'] == true);
  service.on('stop').listen((_) => service.stopSelf());

  void setInfo(String content) {
    if (service is AndroidServiceInstance) {
      service.setForegroundNotificationInfo(
        title: 'GEOSENSE memantau bencana',
        content: content,
      );
    }
  }

  String clock() {
    final t = DateTime.now();
    return '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';
  }

  Future<void> tick() async {
    if (running || OfflineMode.instance.isOffline) return;
    running = true;
    try {
      final pos = await LocationProvider.instance.current(interactive: false);
      final snap = await api.fetchNearby(pos);
      final events = snap.events;

      if (!uiForeground) {
        final fresh = await HazardSeenStore.filterNew(events.map((e) => e.key));
        for (final e in events.where((e) => fresh.contains(e.key))) {
          await HazardNotifier.instance.showHazard(
            key: e.key,
            title: e.title,
            body: e.body,
          );
        }
        if (fresh.isNotEmpty) await HazardSeenStore.markNotifiedNow();
        await HazardSeenStore.markSeen(events.map((e) => e.key));
      }

      setInfo(events.isEmpty
          ? 'Dicek ${clock()} • Tidak ada peringatan'
          : 'Dicek ${clock()} • ${events.length} peringatan aktif');
    } on LocationUnavailable catch (e) {
      setInfo('Lokasi belum tersedia: ${e.message}');
    } on GeohazardException catch (e) {
      setInfo('Gagal memuat data: ${e.message}');
    } catch (_) {
      setInfo('Gagal memuat data, mencoba lagi nanti');
    } finally {
      running = false;
    }
  }

  // Beri waktu UI mengirim status foreground sebelum pemeriksaan pertama.
  Future.delayed(const Duration(seconds: 5), tick);
  Timer.periodic(BackgroundMonitor.interval, (_) => tick());
}
