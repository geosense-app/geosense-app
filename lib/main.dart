import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:new_app/navigation/alert_navigator.dart';
import 'package:new_app/navigation/main_shell.dart';
import 'package:new_app/services/background_monitor.dart';
import 'package:new_app/services/hazard_notifier.dart';
import 'package:new_app/state/hazard_monitor.dart';
import 'package:new_app/state/offline_mode.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await OfflineMode.instance.initialize();

  final monitor = HazardMonitor.instance;
  await monitor.restoreOfflineData();
  monitor.onAutoOpen = AlertNavigator.open;

  // Notifikasi lokal (tanpa FCM). Ketukan notifikasi saat app hidup/di background:
  await HazardNotifier.instance.init(onTap: (_) => monitor.requestOpen());
  await BackgroundMonitor.configure();

  // App dibuka dari notifikasi / full-screen intent (layar terkunci, app mati):
  if (await HazardNotifier.instance.launchedFromAlert()) {
    monitor.requestOpen();
  }

  runApp(const GeoSenseApp());
}

class GeoSenseApp extends StatefulWidget {
  const GeoSenseApp({super.key});

  @override
  State<GeoSenseApp> createState() => _GeoSenseAppState();
}

class _GeoSenseAppState extends State<GeoSenseApp> with WidgetsBindingObserver {
  final HazardMonitor _monitor = HazardMonitor.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _monitor.start();
    _startBackgroundMonitoring();
  }

  Future<void> _startBackgroundMonitoring() async {
    await HazardNotifier.instance.requestPermissionsOnce();
    await BackgroundMonitor.start();
    BackgroundMonitor.setUiForeground(true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        BackgroundMonitor.setUiForeground(true);
        _monitor.start(); // segarkan bila data sudah > 30 detik
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        // Di background, service Android yang memantau & menotifikasi.
        BackgroundMonitor.setUiForeground(false);
        _monitor.stop();
        break;
      case AppLifecycleState.inactive:
        break; // mis. dialog izin; jangan hentikan apa pun
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _monitor.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      debugShowCheckedModeBanner: false,
      home: const MainShell(),
    );
  }
}
