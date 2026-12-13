// Covers offline guide validation, the OSM empty state, and distance math.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geosense_korelasi/main.dart';
import 'package:geosense_korelasi/models/panduan.dart';
import 'package:geosense_korelasi/models/titik_kumpul.dart';
import 'package:geosense_korelasi/services/korelasi_api.dart';
import 'package:geosense_korelasi/services/location_service.dart';
import 'package:geosense_korelasi/services/panduan_repository.dart';
import 'package:geosense_korelasi/services/titik_kumpul_api.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _FakeLocationService extends LocationService {
  _FakeLocationService(this.coordinates);

  final UserCoordinates? coordinates;

  @override
  Future<UserCoordinates?> currentCoordinates() async => coordinates;

  @override
  Future<LocationAccessResult> requestForegroundCoordinates() async {
    return LocationAccessResult(
      status: coordinates == null
          ? LocationAccessStatus.permissionDenied
          : LocationAccessStatus.available,
      coordinates: coordinates,
    );
  }
}

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (int attempt = 0; attempt < 30 && finder.evaluate().isEmpty; attempt++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

String _guideJsonFixture() {
  const List<Map<String, String>> scenarios = [
    {'id': 'gempa-rumah', 'judul': 'Gempa: Di Rumah / Kamar'},
    {'id': 'gempa-kampus-gedung', 'judul': 'Gempa: Di Kampus / Gedung'},
    {
      'id': 'erupsi-gunung-api',
      'judul': 'Erupsi Gunung Api',
    },
    {
      'id': 'tanah-longsor',
      'judul': 'Tanah Longsor',
    },
  ];
  return jsonEncode({
    r'$comment': 'Sumber resmi belum diberikan.',
    'skenario': scenarios
        .map(
          (Map<String, String> scenario) => {
            'id': scenario['id'],
            'judul': scenario['judul'],
            'badge': 'TODO',
            'langkah': [
              {
                'urutan': 1,
                'judul': 'TODO',
                'teks': 'TODO: teks sumber resmi belum diberikan.',
              },
            ],
            'sumber': {'nama': 'TODO', 'url': '', 'tanggalAkses': 'TODO'},
            'terakhirDitinjau': 'TODO',
          },
        )
        .toList(),
  });
}

Map<String, dynamic> _korelasiTestResponse() {
  return {
    'data': {
      'id': 'gempa-test',
      'judul': 'Gempa test',
      'magnitude': 4.0,
      'kedalaman': 10.0,
      'local_datetime': '2026-12-09 00:00:00',
      'time_zone': 'WIB',
      'lokasi': 'lokasi test',
      'kota_terdekat': 'kota test',
      'latitude': -6.2,
      'longitude': 106.8,
      'berpotensi_tsunami': false,
      'intensitas': null,
      'deskripsi_teks': 'deskripsi test',
      'rekomendasi_teks': 'rekomendasi test',
      'sumber_url': 'https://example.com/gempa',
    },
    'metadata': {
      'sumber': 'MAGMA Indonesia, PVMBG',
      'fetched_at': '2026-12-09T00:00:00Z',
      'stale': false,
      'disclaimer': 'Aplikasi ini bukan kanal peringatan resmi PVMBG',
    },
    'curah_hujan': {
      'nilai': null,
      'unit': null,
      'waktu': null,
      'interval_detik': null,
      'sumber': 'Open-Meteo',
      'sumber_url': 'https://open-meteo.com/',
      'latitude': null,
      'longitude': null,
      'keterangan': 'lokasi tidak tersedia',
    },
  };
}

void main() {
  test('loads and validates all four bundled scenarios', () async {
    final List<PanduanSkenario> scenarios = await PanduanRepository().load();

    expect(scenarios, hasLength(4));
    expect(scenarios.first.langkah.first.teks, contains('Getaran akan terasa'));
  });

  test('reports a clear error for malformed offline guide JSON', () async {
    final PanduanRepository repository = PanduanRepository(
      loadAsset: () async => '{not json',
    );

    await expectLater(
      repository.load(),
      throwsA(
        isA<PanduanDataException>().having(
          (PanduanDataException error) => error.message,
          'message',
          contains('rusak'),
        ),
      ),
    );
  });

  testWidgets('shows a sourced TODO guide and the explicit empty OSM state', (
    WidgetTester tester,
  ) async {
    final MockClient correlationClient = MockClient((http.Request _) async {
      return http.Response(jsonEncode(_korelasiTestResponse()), 200);
    });
    final MockClient assemblyClient = MockClient((http.Request request) async {
      expect(request.url.path, '/api/v1/panduan/titik-kumpul');
      expect(request.url.queryParameters['radius'], '5000');
      return http.Response(
        jsonEncode({'data': [], 'attribution': '© OpenStreetMap contributors'}),
        200,
      );
    });

    await tester.pumpWidget(
      GeoSenseApp(
        api: KorelasiApi(
          client: correlationClient,
          baseUrl: 'http://mock-backend:3000',
        ),
        panduanRepository: PanduanRepository(
          loadAsset: () async => _guideJsonFixture(),
        ),
        titikKumpulApi: TitikKumpulApi(
          client: assemblyClient,
          baseUrl: 'http://mock-backend:3000',
        ),
        locationService: _FakeLocationService(
          const UserCoordinates(-6.2, 106.8),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('nav-panduan')));
    await _pumpUntilFound(tester, find.text('Pilih skenario'));
    await tester.drag(
      find.byKey(const Key('panduan-scroll')),
      const Offset(0, -350),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('TODO: teks sumber resmi belum diberikan.'),
      findsOneWidget,
    );
    await tester.drag(
      find.byKey(const Key('panduan-scroll')),
      const Offset(0, -900),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Aplikasi ini bukan kanal peringatan resmi PVMBG'),
      findsOneWidget,
    );
    expect(find.text('© OpenStreetMap contributors (ODbL)'), findsOneWidget);

    await tester.ensureVisible(find.text('Cari di sekitar'));
    await tester.tap(find.text('Cari di sekitar'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Belum ada titik kumpul tercatat di OpenStreetMap di sekitarmu.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('does not request or show distance without location permission', (
    WidgetTester tester,
  ) async {
    final MockClient correlationClient = MockClient((http.Request _) async {
      return http.Response(jsonEncode(_korelasiTestResponse()), 200);
    });
    int assemblyRequestCount = 0;
    final MockClient assemblyClient = MockClient((http.Request _) async {
      assemblyRequestCount++;
      return http.Response(
        jsonEncode({
          'data': [
            {'id': 'node/1', 'nama': 'Point', 'lat': -6.2, 'lng': 106.8},
          ],
        }),
        200,
      );
    });

    await tester.pumpWidget(
      GeoSenseApp(
        api: KorelasiApi(
          client: correlationClient,
          baseUrl: 'http://mock-backend:3000',
        ),
        panduanRepository: PanduanRepository(
          loadAsset: () async => _guideJsonFixture(),
        ),
        titikKumpulApi: TitikKumpulApi(
          client: assemblyClient,
          baseUrl: 'http://mock-backend:3000',
        ),
        locationService: _FakeLocationService(null),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav-panduan')));
    await _pumpUntilFound(tester, find.text('Pilih skenario'));
    await tester.drag(
      find.byKey(const Key('panduan-scroll')),
      const Offset(0, -2000),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cari di sekitar'));
    await _pumpUntilFound(
      tester,
      find.text('Lokasi tidak tersedia. Jarak tidak ditampilkan.'),
    );

    expect(assemblyRequestCount, 0);
    expect(
      find.text('Lokasi tidak tersedia. Jarak tidak ditampilkan.'),
      findsOneWidget,
    );
    expect(find.text('111 m'), findsNothing);
  });

  test('computes distance with the Haversine formula', () {
    const TitikKumpul point = TitikKumpul(
      id: 'node/1',
      nama: null,
      latitude: 0.001,
      longitude: 0,
    );

    expect(point.distanceFrom(0, 0), closeTo(111.2, 0.2));
  });
}
