import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geosense_korelasi/main.dart';
import 'package:geosense_korelasi/screens/korelasi_screen.dart';
import 'package:geosense_korelasi/services/korelasi_api.dart';
import 'package:geosense_korelasi/services/location_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const String _fetchedAt = '2026-12-12T00:00:00.000Z';
const String _sourceUrl =
    'https://vsi.esdm.go.id/data/api/v2/earthquake-tsunami/event-1';
const String _rainSourceUrl = 'https://open-meteo.com/';
const String _recommendation =
    '1. Masyarakat diimbau tetap tenang.\n\n2. Ikuti arahan petugas.';

Map<String, dynamic> _backendResponse({
  bool stale = false,
  Object? intensitas,
  bool berpotensiTsunami = false,
  String fetchedAt = _fetchedAt,
  Object? rainValue,
  Object? rainInterval = 900,
  String? rainNote,
  String? rainTime,
  num? rainLatitude,
  num? rainLongitude,
}) {
  return {
    'data': {
      'id': 'event-1',
      'judul': 'ANALISIS GEOLOGI KEJADIAN GEMPA BUMI DI SULAWESI UTARA',
      'magnitude': 5.4,
      'kedalaman': 10.0,
      'local_datetime': '2026-11-22 14:54:39',
      'time_zone': 'WIB',
      'lokasi': 'MELONGUANE-SULUT',
      'kota_terdekat': '98 km BaratDaya MELONGUANE-SULUT',
      'latitude': 3.12,
      'longitude': 126.57,
      'berpotensi_tsunami': berpotensiTsunami,
      'intensitas': intensitas,
      'deskripsi_teks': 'Gempa bumi terjadi pada hari Minggu.',
      'rekomendasi_teks': _recommendation,
      'sumber_url': _sourceUrl,
    },
    'metadata': {
      'sumber': 'MAGMA Indonesia, PVMBG',
      'fetched_at': fetchedAt,
      'stale': stale,
      'disclaimer': 'Aplikasi ini bukan kanal peringatan resmi PVMBG',
    },
    'curah_hujan': {
      'nilai': rainValue,
      'unit': rainValue == null ? null : 'mm',
      'waktu': rainValue == null ? null : rainTime ?? '2026-12-12T08:00',
      'interval_detik': rainInterval,
      'sumber': 'Open-Meteo',
      'sumber_url': _rainSourceUrl,
      'latitude': rainValue == null ? null : rainLatitude ?? -6.20,
      'longitude': rainValue == null ? null : rainLongitude ?? 106.80,
      'keterangan':
          rainNote ?? (rainValue == null ? 'lokasi tidak tersedia' : null),
    },
  };
}

http.Response _successResponse({
  bool stale = false,
  Object? intensitas,
  bool berpotensiTsunami = false,
  String fetchedAt = _fetchedAt,
  Object? rainValue,
  Object? rainInterval = 900,
  String? rainNote,
  String? rainTime,
  num? rainLatitude,
  num? rainLongitude,
}) {
  return http.Response(
    jsonEncode(
      _backendResponse(
        stale: stale,
        intensitas: intensitas,
        berpotensiTsunami: berpotensiTsunami,
        fetchedAt: fetchedAt,
        rainValue: rainValue,
        rainInterval: rainInterval,
        rainNote: rainNote,
        rainTime: rainTime,
        rainLatitude: rainLatitude,
        rainLongitude: rainLongitude,
      ),
    ),
    200,
    headers: {'content-type': 'application/json'},
  );
}

class _FakeLocationService extends LocationService {
  _FakeLocationService(this.result);

  LocationAccessResult result;
  int requestCount = 0;
  int appSettingsCount = 0;
  int locationSettingsCount = 0;

  @override
  Future<LocationAccessResult> requestForegroundCoordinates() async {
    requestCount++;
    return result;
  }

  @override
  Future<UserCoordinates?> currentCoordinates() async => result.coordinates;

  @override
  Future<bool> openAppSettings() async {
    appSettingsCount++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    locationSettingsCount++;
    return true;
  }
}

LocationAccessResult _locationResult({
  LocationAccessStatus status = LocationAccessStatus.available,
  double latitude = -6.201,
  double longitude = 106.801,
}) {
  return LocationAccessResult(
    status: status,
    coordinates: status == LocationAccessStatus.available
        ? UserCoordinates(latitude, longitude)
        : null,
  );
}

Widget _screen(
  KorelasiApi api, {
  required _FakeLocationService locationService,
}) {
  return GeoSenseApp(api: api, locationService: locationService);
}

void _useTallViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

String _localFetchedAt() {
  final DateTime local = DateTime.parse(_fetchedAt).toLocal();
  String twoDigits(int number) => number.toString().padLeft(2, '0');
  return '${twoDigits(local.day)}-${twoDigits(local.month)}-${local.year} '
      '${twoDigits(local.hour)}:${twoDigits(local.minute)}:${twoDigits(local.second)}';
}

void main() {
  testWidgets(
    'loads earthquake data and omits coordinates without permission',
    (WidgetTester tester) async {
      _useTallViewport(tester);
      http.Request? receivedRequest;
      final _FakeLocationService location = _FakeLocationService(
        _locationResult(status: LocationAccessStatus.permissionDenied),
      );
      final MockClient client = MockClient((http.Request request) async {
        receivedRequest = request;
        return _successResponse();
      });

      await tester.pumpWidget(
        _screen(
          KorelasiApi(client: client, baseUrl: 'http://mock-backend:3000'),
          locationService: location,
        ),
      );
      await tester.pumpAndSettle();

      expect(receivedRequest?.url.path, '/api/v1/korelasi');
      expect(receivedRequest?.url.queryParameters, isEmpty);
      expect(
        find.text('ANALISIS GEOLOGI KEJADIAN GEMPA BUMI DI SULAWESI UTARA'),
        findsOneWidget,
      );
      expect(find.text('Magnitudo'), findsOneWidget);
      expect(find.text('5.4'), findsOneWidget);
      expect(find.text('Kedalaman'), findsOneWidget);
      expect(find.text('10.0 km'), findsOneWidget);
      expect(find.text('Waktu kejadian'), findsOneWidget);
      expect(find.text('2026-11-22 14:54:39 WIB'), findsOneWidget);
      expect(find.text('MELONGUANE-SULUT'), findsOneWidget);
      expect(find.text('Berpotensi tsunami: Tidak'), findsOneWidget);
      expect(find.text('Tidak ada data'), findsOneWidget);
      expect(
        find.text('Aktifkan lokasi untuk melihat curah hujan di sekitarmu'),
        findsOneWidget,
      );
      expect(find.text('Izinkan lokasi'), findsOneWidget);
      expect(find.text('Diambil: ${_localFetchedAt()}'), findsOneWidget);
      expect(find.text('Sumber: MAGMA Indonesia, PVMBG'), findsWidgets);
      expect(
        find.text('Aplikasi ini bukan kanal peringatan resmi PVMBG'),
        findsOneWidget,
      );
      expect(find.textContaining('Data terakhir diperbarui'), findsNothing);
      expect(find.textContaining('AKTIF'), findsNothing);
      expect(find.textContaining('Risiko'), findsNothing);
      expect(find.text('Gempa Terkini'), findsNothing);
    },
  );

  testWidgets('sends coarse rounded coordinates and shows Open-Meteo data', (
    WidgetTester tester,
  ) async {
    _useTallViewport(tester);
    http.Request? receivedRequest;
    final MockClient client = MockClient((http.Request request) async {
      receivedRequest = request;
      return _successResponse(rainValue: 0.0);
    });

    await tester.pumpWidget(
      _screen(
        KorelasiApi(client: client, baseUrl: 'http://mock-backend:3000'),
        locationService: _FakeLocationService(_locationResult()),
      ),
    );
    await tester.pumpAndSettle();

    expect(receivedRequest?.url.queryParameters, {
      'lat': '-6.20',
      'lon': '106.80',
    });
    expect(find.text('Data pendamping (bukan dari MAGMA)'), findsOneWidget);
    expect(find.text('0,0 mm'), findsOneWidget);
    expect(find.text('Interval data'), findsOneWidget);
    expect(find.text('15 menit'), findsOneWidget);
    expect(find.text('Waktu data (waktu setempat)'), findsOneWidget);
    expect(find.text('12 Des 2026, 08:00 (waktu setempat)'), findsOneWidget);
    expect(find.text('-6.20, 106.80'), findsOneWidget);
    expect(find.text('Sumber: Open-Meteo (data model cuaca)'), findsOneWidget);
    expect(find.text('mm/jam'), findsNothing);
    expect(find.textContaining('15 menit terakhir'), findsNothing);
  });

  testWidgets(
    'formats decimal rainfall and source time without changing data',
    (WidgetTester tester) async {
      _useTallViewport(tester);
      final MockClient client = MockClient((http.Request request) async {
        return _successResponse(
          rainValue: 2.5,
          rainTime: '2026-12-12T08:45',
          rainLatitude: -6.201,
          rainLongitude: 106.801,
        );
      });

      await tester.pumpWidget(
        _screen(
          KorelasiApi(client: client, baseUrl: 'http://mock-backend:3000'),
          locationService: _FakeLocationService(_locationResult()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2,5 mm'), findsOneWidget);
      expect(find.text('12 Des 2026, 08:45 (waktu setempat)'), findsOneWidget);
      expect(find.text('-6.20, 106.80'), findsOneWidget);
    },
  );

  testWidgets('does not show interval if the backend omits it', (
    WidgetTester tester,
  ) async {
    _useTallViewport(tester);
    final MockClient client = MockClient((http.Request request) async {
      return _successResponse(rainValue: 0, rainInterval: null);
    });
    await tester.pumpWidget(
      _screen(
        KorelasiApi(client: client, baseUrl: 'http://mock-backend:3000'),
        locationService: _FakeLocationService(_locationResult()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('0 mm'), findsOneWidget);
    expect(find.text('Interval data'), findsNothing);
  });

  testWidgets('shows backend rainfall explanation when value is null', (
    WidgetTester tester,
  ) async {
    _useTallViewport(tester);
    final MockClient client = MockClient((http.Request request) async {
      return _successResponse(rainNote: 'Open-Meteo tidak dapat dijangkau');
    });
    await tester.pumpWidget(
      _screen(
        KorelasiApi(client: client, baseUrl: 'http://mock-backend:3000'),
        locationService: _FakeLocationService(_locationResult()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Open-Meteo tidak dapat dijangkau'), findsOneWidget);
    expect(
      find.text('ANALISIS GEOLOGI KEJADIAN GEMPA BUMI DI SULAWESI UTARA'),
      findsOneWidget,
    );
    expect(find.text('Interval data'), findsNothing);
  });

  testWidgets('opens the Open-Meteo source URL', (WidgetTester tester) async {
    _useTallViewport(tester);
    String? launchedUrl;
    const MethodChannel channel = MethodChannel(
      'plugins.flutter.io/url_launcher',
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      MethodCall call,
    ) async {
      launchedUrl = (call.arguments as Map<Object?, Object?>)['url'] as String;
      return true;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    final MockClient client = MockClient((http.Request request) async {
      return _successResponse(rainValue: 0);
    });
    await tester.pumpWidget(
      _screen(
        KorelasiApi(client: client, baseUrl: 'http://mock-backend:3000'),
        locationService: _FakeLocationService(_locationResult()),
      ),
    );
    await tester.pumpAndSettle();

    final Finder sourceFinder = find.text(
      'Sumber: Open-Meteo (data model cuaca)',
    );

    await tester.ensureVisible(sourceFinder);
    await tester.pumpAndSettle();

    await tester.tap(sourceFinder);
    await tester.pumpAndSettle();

    expect(launchedUrl, _rainSourceUrl);
  });

  testWidgets(
    'opens app settings after location permission is permanently denied',
    (WidgetTester tester) async {
      _useTallViewport(tester);
      final _FakeLocationService location = _FakeLocationService(
        _locationResult(status: LocationAccessStatus.permissionDeniedForever),
      );
      final MockClient client = MockClient((http.Request request) async {
        return _successResponse();
      });
      await tester.pumpWidget(
        _screen(
          KorelasiApi(client: client, baseUrl: 'http://mock-backend:3000'),
          locationService: location,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Izinkan lokasi'));
      await tester.pumpAndSettle();

      expect(location.appSettingsCount, 1);
      expect(location.locationSettingsCount, 0);
    },
  );

  testWidgets('opens location settings when location services are off', (
    WidgetTester tester,
  ) async {
    _useTallViewport(tester);
    final _FakeLocationService location = _FakeLocationService(
      _locationResult(status: LocationAccessStatus.serviceDisabled),
    );
    final MockClient client = MockClient((http.Request request) async {
      return _successResponse();
    });
    await tester.pumpWidget(
      _screen(
        KorelasiApi(client: client, baseUrl: 'http://mock-backend:3000'),
        locationService: location,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Izinkan lokasi'));
    await tester.pumpAndSettle();

    expect(location.locationSettingsCount, 1);
  });

  testWidgets('expands recommendation and opens the MAGMA source URL', (
    WidgetTester tester,
  ) async {
    _useTallViewport(tester);
    String? launchedUrl;
    const MethodChannel channel = MethodChannel(
      'plugins.flutter.io/url_launcher',
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      MethodCall call,
    ) async {
      launchedUrl = (call.arguments as Map<Object?, Object?>)['url'] as String;
      return true;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    final MockClient client = MockClient((http.Request request) async {
      return _successResponse();
    });

    await tester.pumpWidget(
      _screen(
        KorelasiApi(client: client, baseUrl: 'http://mock-backend:3000'),
        locationService: _FakeLocationService(
          _locationResult(status: LocationAccessStatus.permissionDenied),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(_recommendation), findsNothing);
    await tester.tap(find.text('Rekomendasi dari MAGMA'));
    await tester.pumpAndSettle();
    expect(find.text(_recommendation), findsOneWidget);

    await tester.tap(find.text('Lihat di MAGMA'));
    await tester.pumpAndSettle();

    expect(launchedUrl, _sourceUrl);
  });

  testWidgets('shows MAGMA stale banner without marking rainfall stale', (
    WidgetTester tester,
  ) async {
    _useTallViewport(tester);
    final MockClient client = MockClient((http.Request request) async {
      return _successResponse(
        stale: true,
        intensitas: 'III MMI',
        berpotensiTsunami: true,
        rainValue: 0,
      );
    });

    await tester.pumpWidget(
      _screen(
        KorelasiApi(client: client, baseUrl: 'http://mock-backend:3000'),
        locationService: _FakeLocationService(_locationResult()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Berpotensi tsunami: Ya'), findsOneWidget);
    expect(find.text('III MMI'), findsOneWidget);
    expect(
      find.text('Data terakhir diperbarui: ${_localFetchedAt()}'),
      findsOneWidget,
    );
    expect(find.text('Data curah hujan terakhir ditampilkan.'), findsNothing);
  });

  testWidgets(
    'keeps both cards data and marks each stale after refresh fails',
    (WidgetTester tester) async {
      _useTallViewport(tester);
      int requestCount = 0;
      final MockClient client = MockClient((http.Request request) async {
        requestCount++;
        if (requestCount == 2) {
          return http.Response('Unavailable', 503);
        }
        return _successResponse(
          fetchedAt: '2026-12-12T00:05:00.000Z',
          rainValue: 0,
        );
      });
      await tester.pumpWidget(
        _screen(
          KorelasiApi(client: client, baseUrl: 'http://mock-backend:3000'),
          locationService: _FakeLocationService(_locationResult()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, 400));
      await tester.pumpAndSettle();

      expect(requestCount, 2);
      expect(
        find.textContaining('ANALISIS GEOLOGI KEJADIAN GEMPA'),
        findsOneWidget,
      );
      expect(find.text('0 mm'), findsOneWidget);
      expect(find.text('Data gempa gagal dimuat.'), findsOneWidget);
      expect(find.text('Data curah hujan gagal diperbarui.'), findsOneWidget);

      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Data terakhir diperbarui:'), findsNothing);
      expect(find.text('Data curah hujan gagal diperbarui.'), findsNothing);
      expect(requestCount, 3);
    },
  );

  testWidgets('keeps Korelasi populated after switching tabs', (
    WidgetTester tester,
  ) async {
    _useTallViewport(tester);
    int requestCount = 0;
    final MockClient client = MockClient((http.Request request) async {
      requestCount++;
      return _successResponse();
    });

    await tester.pumpWidget(
      _screen(
        KorelasiApi(client: client, baseUrl: 'http://mock-backend:3000'),
        locationService: _FakeLocationService(
          _locationResult(status: LocationAccessStatus.permissionDenied),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav-feed')));
    await tester.pumpAndSettle();
    expect(find.text('Segera hadir'), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav-korelasi')));
    await tester.pumpAndSettle();
    expect(
      find.text('ANALISIS GEOLOGI KEJADIAN GEMPA BUMI DI SULAWESI UTARA'),
      findsOneWidget,
    );
    expect(requestCount, 1);
  });

  testWidgets('centers content and caps its width on wide screens', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final MockClient client = MockClient((http.Request request) async {
      return _successResponse();
    });
    await tester.pumpWidget(
      _screen(
        KorelasiApi(client: client, baseUrl: 'http://mock-backend:3000'),
        locationService: _FakeLocationService(
          _locationResult(status: LocationAccessStatus.permissionDenied),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.getSize(find.byType(KorelasiScreen)).width, 430);
  });
}
