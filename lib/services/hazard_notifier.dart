import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pembungkus notifikasi lokal (tanpa FCM / layanan pihak ketiga).
/// Notifikasi peringatan memakai full-screen intent: saat layar terkunci/mati,
/// Android langsung membuka aplikasi (halaman Guard Alert).
class HazardNotifier {
  HazardNotifier._();
  static final HazardNotifier instance = HazardNotifier._();

  static const String alertChannelId = 'hazard_alerts';
  static const String monitorChannelId = 'hazard_monitor';
  static const int monitorNotificationId = 8800;
  static const String payloadPrefix = 'hazard:';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> init({void Function(String? payload)? onTap}) async {
    if (!supported || _ready) return;

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) => onTap?.call(r.payload),
    );

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      alertChannelId,
      'Peringatan Bencana',
      description: 'Peringatan gempa, tsunami, gunung api, dan gerakan tanah di sekitar Anda.',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    ));
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      monitorChannelId,
      'Pemantauan Bencana',
      description: 'Notifikasi tetap saat aplikasi memantau bencana di latar belakang.',
      importance: Importance.low,
    ));
    _ready = true;
  }

  /// Minta izin notifikasi (Android 13+) dan full-screen intent (Android 14+). Sekali saja.
  Future<void> requestPermissionsOnce() async {
    if (!supported) return;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('notif_perm_asked') == true) return;
    await prefs.setBool('notif_perm_asked', true);

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    await android?.requestFullScreenIntentPermission();

    await _plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  /// True bila aplikasi dibuka dari notifikasi peringatan (termasuk full-screen intent).
  Future<bool> launchedFromAlert() async {
    if (!supported) return false;
    final d = await _plugin.getNotificationAppLaunchDetails();
    if (d == null || !d.didNotificationLaunchApp) return false;
    return d.notificationResponse?.payload?.startsWith(payloadPrefix) ?? false;
  }

  Future<void> showHazard({
    required String key,
    required String title,
    required String body,
  }) async {
    if (!supported) return;
    await _plugin.show(
      id: _idFor(key),
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          alertChannelId,
          'Peringatan Bencana',
          channelDescription:
              'Peringatan gempa, tsunami, gunung api, dan gerakan tanah di sekitar Anda.',
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          fullScreenIntent: true,
          visibility: NotificationVisibility.public,
          color: const Color(0xFF8D1024),
          styleInformation: BigTextStyleInformation(body),
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
          interruptionLevel: InterruptionLevel.timeSensitive,
        ),
      ),
      payload: '$payloadPrefix$key',
    );
  }

  /// FNV-1a 31-bit: id stabil per kejadian dan tidak bentrok dengan notifikasi service.
  int _idFor(String key) {
    var h = 0x811C9DC5;
    for (final c in key.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0x7FFFFFFF;
    }
    return h == monitorNotificationId ? h + 1 : h;
  }
}
