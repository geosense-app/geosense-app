
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';

import 'config/api_config.dart';
import 'navigation/alert_navigator.dart';
import 'navigation/main_shell.dart';
import 'services/background_monitor.dart';
import 'services/hazard_notifier.dart';
import 'state/hazard_monitor.dart';
import 'state/offline_mode.dart';

import 'screens/splash_screen.dart';
import 'services/korelasi_api.dart';
import 'services/location_service.dart';
import 'services/panduan_repository.dart';
import 'services/titik_kumpul_api.dart';
import 'services/titik_pantau_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await ApiConfig.ensureLoaded(); // baca alamat backend dari .env

  await OfflineMode.instance.initialize();

  final monitor = HazardMonitor.instance;
  await monitor.restoreOfflineData();
  monitor.onAutoOpen = AlertNavigator.open;

  await HazardNotifier.instance.init(
    onTap: (_) => monitor.requestOpen(),
  );

  await BackgroundMonitor.configure();

  if (await HazardNotifier.instance.launchedFromAlert()) {
    monitor.requestOpen();
  }

  runApp(const GeoSenseApp());
}

class GeoSenseApp extends StatefulWidget {
  const GeoSenseApp({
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

  @override
  State<GeoSenseApp> createState() => _GeoSenseAppState();
}

class _GeoSenseAppState extends State<GeoSenseApp>
    with WidgetsBindingObserver {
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
        _monitor.start();
        break;

      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        BackgroundMonitor.setUiForeground(false);
        _monitor.stop();
        break;

      case AppLifecycleState.inactive:
        break;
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
      title: 'GeoSense Korelasi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF78131F),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFEEEEEE),
        fontFamily: 'Inter',
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: GeoSenseSplashScreen(
        // Setelah splash -> MainShell, dengan Radar sebagai halaman awal.
        homeBuilder: (BuildContext context) => MainShell(
          api: widget.api,
          panduanRepository: widget.panduanRepository,
          titikKumpulApi: widget.titikKumpulApi,
          locationService: widget.locationService,
          titikPantauStorage: widget.titikPantauStorage,
        ),
      ),
    );
  }
}
