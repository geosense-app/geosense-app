import 'package:material_ui/material_ui.dart';

import 'app_shell.dart';
import 'screens/splash_screen.dart';
import 'services/korelasi_api.dart';
import 'services/location_service.dart';
import 'services/panduan_repository.dart';
import 'services/titik_kumpul_api.dart';
import 'services/titik_pantau_storage.dart';

void main() {
  runApp(const GeoSenseApp());
}

class GeoSenseApp extends StatelessWidget {
  const GeoSenseApp({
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
  Widget build(BuildContext context) {
    return MaterialApp(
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
        homeBuilder: (BuildContext context) => AppShell(
          api: api,
          panduanRepository: panduanRepository,
          titikKumpulApi: titikKumpulApi,
          locationService: locationService,
          titikPantauStorage: titikPantauStorage,
        ),
      ),
    );
  }
}
