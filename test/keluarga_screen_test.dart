import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geosense_korelasi/main.dart';
import 'package:geosense_korelasi/models/titik_pantau.dart';
import 'package:geosense_korelasi/screens/keluarga_screen.dart';
import 'package:geosense_korelasi/services/korelasi_api.dart';
import 'package:geosense_korelasi/services/location_service.dart';
import 'package:geosense_korelasi/services/panduan_repository.dart';
import 'package:geosense_korelasi/services/titik_pantau_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _fetchedAt = '2026-12-12T00:00:00.000Z';
const String _sourceUrl =
    'https://vsi.esdm.go.id/data/api/v2/earthquake-tsunami/event-1';

Map<String, dynamic> _magmaResponse({
  double latitude = -6.9175,
  double longitude = 107.6191,
  num magnitude = 4.8,
  num kedalaman = 10.5,
  bool stale = false,
}) {
  return <String, dynamic>{
    'data': <String, dynamic>{
      'id': 'event-1',
      'judul': 'ANALISIS GEOLOGI KEJADIAN GEMPA BUMI JAWA BARAT',
      'magnitude': magnitude,
      'kedalaman': kedalaman,
      'local_datetime': '2026-12-12 09:42:00',
      'time_zone': 'WIB',
      'lokasi': 'KAB. BANDUNG BARAT-JABAR',
      'kota_terdekat': '12 km BaratLaut KOTA BANDUNG-JABAR',
      'latitude': latitude,
      'longitude': longitude,
      'berpotensi_tsunami': false,
      'intensitas': 'III MMI',
      'deskripsi_teks': 'Gempa bumi dirasakan di wilayah Bandung.',
      'rekomendasi_teks': 'Ikuti informasi resmi PVMBG dan BMKG.',
      'sumber_url': _sourceUrl,
    },
    'metadata': <String, dynamic>{
      'sumber': 'MAGMA Indonesia, PVMBG',
      'fetched_at': _fetchedAt,
      'stale': stale,
      'disclaimer': 'Aplikasi ini bukan kanal peringatan resmi PVMBG',
    },
    'curah_hujan': <String, dynamic>{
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

class _StubLocationService extends LocationService {
  @override
  Future<LocationAccessResult> requestForegroundCoordinates() async {
    return const LocationAccessResult(
      status: LocationAccessStatus.permissionDenied,
    );
  }

  @override
  Future<UserCoordinates?> currentCoordinates() async => null;
}

String _guideJsonFixture() {
  return jsonEncode(<String, dynamic>{
    'skenario': <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 'gempa-rumah',
        'judul': 'Gempa: Di Rumah / Kamar',
        'badge': 'BNPB',
        'langkah': <Map<String, dynamic>>[
          <String, dynamic>{
            'urutan': 1,
            'judul': 'Berlindung',
            'teks': 'Lindungi kepala di bawah meja kokoh.',
          },
        ],
        'sumber': <String, String>{
          'nama': 'BNPB',
          'url': 'https://bnpb.go.id/',
          'tanggalAkses': '2026-12-12',
        },
        'terakhirDitinjau': '2026-12-12',
      },
    ],
  });
}

void _usePhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('renders logo on all tab headers without Night Guard', (
    WidgetTester tester,
  ) async {
    _usePhoneViewport(tester);
    final MockClient client = MockClient((http.Request request) async {
      return http.Response(jsonEncode(_magmaResponse()), 200);
    });

    await tester.pumpWidget(
      GeoSenseApp(
        api: KorelasiApi(client: client, baseUrl: 'http://mock-backend:3000'),
        panduanRepository: PanduanRepository(
          loadAsset: () async => _guideJsonFixture(),
        ),
        locationService: _StubLocationService(),
      ),
    );
    await tester.pumpAndSettle();

    final Finder logoFinder = find.byWidgetPredicate(
      (Widget widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName == 'assets/images/logo.png',
    );

    const List<String> navKeys = <String>[
      'nav-feed',
      'nav-korelasi',
      'nav-radar-utama',
      'nav-panduan',
      'nav-keluarga',
    ];

    for (final String key in navKeys) {
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      expect(logoFinder, findsOneWidget, reason: 'Logo missing on $key');
      expect(find.text('GEOSENSE'), findsOneWidget);
      expect(find.textContaining('Night Guard'), findsNothing);
    }

    expect(find.text('Titik Pantau Keluarga'), findsOneWidget);
    expect(find.text('Info Resmi untuk Dibagikan'), findsOneWidget);
    await tester.drag(
      find.byKey(const Key('keluarga-scroll')),
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    expect(find.text('Triase dan Mode Relawan — Segera Hadir'), findsOneWidget);
    expect(find.text('Segera hadir'), findsNothing);
    expect(find.text('AMAN'), findsNothing);
    expect(find.text('WASPADA'), findsNothing);
    expect(find.text('KRITIS'), findsNothing);
    expect(find.text('SIAGA'), findsNothing);
    expect(find.text('Triase Fasilitas'), findsNothing);
    expect(find.text('Mode Relawan'), findsNothing);
  });

  testWidgets(
    'validates, adds max 5, edits, deletes, and persists watchpoints locally without backend requests',
    (WidgetTester tester) async {
      _usePhoneViewport(tester);
      int apiRequests = 0;
      final MockClient client = MockClient((http.Request request) async {
        apiRequests++;
        return http.Response(
          jsonEncode(_magmaResponse(latitude: 0, longitude: 0)),
          200,
        );
      });

      final TitikPantauStorage storage = TitikPantauStorage();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: KeluargaScreen(
              api: KorelasiApi(
                client: client,
                baseUrl: 'http://mock-backend:3000',
              ),
              storage: storage,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(apiRequests, 1);

      // Validate empty/invalid input in form.
      await tester.tap(find.byKey(const Key('add-watchpoint-btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('save-watchpoint-btn')));
      await tester.pumpAndSettle();
      expect(find.text('Nama titik wajib diisi.'), findsOneWidget);
      expect(
        find.text('Latitude harus berupa angka antara -90 dan 90.'),
        findsOneWidget,
      );
      expect(
        find.text('Longitude harus berupa angka antara -180 dan 180.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('watchpoint-name-field')),
        'Posko 1',
      );
      await tester.enterText(
        find.byKey(const Key('watchpoint-lat-field')),
        '95',
      );
      await tester.enterText(
        find.byKey(const Key('watchpoint-lon-field')),
        '200',
      );
      await tester.tap(find.byKey(const Key('save-watchpoint-btn')));
      await tester.pumpAndSettle();
      expect(
        find.text('Latitude harus berupa angka antara -90 dan 90.'),
        findsOneWidget,
      );
      expect(
        find.text('Longitude harus berupa angka antara -180 dan 180.'),
        findsOneWidget,
      );

      // Save valid point #1 (~111 m from 0,0).
      await tester.enterText(
        find.byKey(const Key('watchpoint-lat-field')),
        '0.001',
      );
      await tester.enterText(
        find.byKey(const Key('watchpoint-lon-field')),
        '0',
      );
      await tester.tap(find.byKey(const Key('save-watchpoint-btn')));
      await tester.pumpAndSettle();

      expect(find.text('Posko 1'), findsOneWidget);
      expect(
        find.text('Jarak dihitung aplikasi (garis lurus)'),
        findsOneWidget,
      );
      expect(find.text('Jarak garis lurus: 111 m'), findsOneWidget);

      // Add points #2..#5.
      for (int i = 2; i <= 5; i++) {
        await tester.tap(find.byKey(const Key('add-watchpoint-btn')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('watchpoint-name-field')),
          'Posko $i',
        );
        await tester.enterText(
          find.byKey(const Key('watchpoint-lat-field')),
          '0.1',
        );
        await tester.enterText(
          find.byKey(const Key('watchpoint-lon-field')),
          '0',
        );
        await tester.tap(find.byKey(const Key('save-watchpoint-btn')));
        await tester.pumpAndSettle();
      }

      expect(find.text('Tersimpan lokal di perangkat (5/5)'), findsOneWidget);
      final FilledButton addButton = tester.widget<FilledButton>(
        find.byKey(const Key('add-watchpoint-btn')),
      );
      expect(addButton.onPressed, isNull);

      // Verify persistence across reload.
      final List<TitikPantau> persisted = await storage.load();
      expect(persisted, hasLength(5));
      expect(persisted.first.nama, 'Posko 1');

      // Edit first point.
      await tester.tap(
        find.byKey(Key('edit-watchpoint-${persisted.first.id}')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('watchpoint-name-field')),
        'Rumah Orang Tua',
      );
      await tester.tap(find.byKey(const Key('save-watchpoint-btn')));
      await tester.pumpAndSettle();
      expect(find.text('Rumah Orang Tua'), findsOneWidget);

      // Delete first point.
      await tester.tap(
        find.byKey(Key('delete-watchpoint-${persisted.first.id}')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(find.text('Rumah Orang Tua'), findsNothing);
      expect(find.text('Tersimpan lokal di perangkat (4/5)'), findsOneWidget);

      // No backend calls were triggered by watchpoint operations.
      expect(apiRequests, 1);
    },
  );

  testWidgets(
    'quick buttons only fill message and Salin copies exact MAGMA data with metadata and disclaimer',
    (WidgetTester tester) async {
      _usePhoneViewport(tester);
      int apiRequests = 0;
      String? copiedText;

      final MockClient client = MockClient((http.Request request) async {
        apiRequests++;
        return http.Response(
          jsonEncode(
            _magmaResponse(
              latitude: -6.91234,
              longitude: 107.61987,
              magnitude: 4.8,
              kedalaman: 10.5,
            ),
          ),
          200,
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: KeluargaScreen(
              api: KorelasiApi(
                client: client,
                baseUrl: 'http://mock-backend:3000',
              ),
              copyToClipboard: (String text) async {
                copiedText = text;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(apiRequests, 1);

      await tester.ensureVisible(find.byKey(const Key('quick-message-aman')));
      await tester.tap(find.byKey(const Key('quick-message-aman')));
      await tester.pumpAndSettle();

      TextField field = tester.widget<TextField>(
        find.byKey(const Key('official-share-message-field')),
      );
      expect(field.controller?.text, 'Saya aman');
      expect(apiRequests, 1);

      await tester.tap(find.byKey(const Key('quick-message-bantuan')));
      await tester.pumpAndSettle();
      field = tester.widget<TextField>(
        find.byKey(const Key('official-share-message-field')),
      );
      expect(field.controller?.text, 'Butuh bantuan');
      expect(apiRequests, 1);

      await tester.ensureVisible(
        find.byKey(const Key('copy-official-info-btn')),
      );
      await tester.tap(find.byKey(const Key('copy-official-info-btn')));
      await tester.pumpAndSettle();

      expect(copiedText, isNotNull);
      expect(copiedText, contains('Butuh bantuan'));
      expect(
        copiedText,
        contains('ANALISIS GEOLOGI KEJADIAN GEMPA BUMI JAWA BARAT'),
      );
      expect(copiedText, contains('Magnitudo: 4.8'));
      expect(copiedText, contains('Kedalaman: 10.5 km'));
      expect(copiedText, contains('Koordinat episenter: -6.91234, 107.61987'));
      expect(copiedText, contains('Sumber data: MAGMA Indonesia, PVMBG'));
      expect(copiedText, contains(_fetchedAt));
      expect(copiedText, contains('Disclaimer:'));
      expect(
        find.text('Informasi resmi berhasil disalin ke clipboard.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'handles unavailable MAGMA data without fake coordinates or fake earthquake info',
    (WidgetTester tester) async {
      _usePhoneViewport(tester);
      String? copiedText;

      SharedPreferences.setMockInitialValues(<String, Object>{
        TitikPantauStorage.storageKey: jsonEncode(<Map<String, dynamic>>[
          <String, dynamic>{
            'id': '1',
            'nama': 'Rumah',
            'latitude': -6.9175,
            'longitude': 107.6191,
          },
        ]),
      });

      final MockClient client = MockClient((http.Request request) async {
        return http.Response('Service unavailable', 503);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: KeluargaScreen(
              api: KorelasiApi(
                client: client,
                baseUrl: 'http://mock-backend:3000',
              ),
              copyToClipboard: (String text) async {
                copiedText = text;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Jarak belum dapat dihitung karena koordinat gempa MAGMA belum tersedia.',
        ),
        findsOneWidget,
      );
      expect(find.text('Jarak belum dapat dihitung'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('copy-official-info-btn')),
      );
      await tester.tap(find.byKey(const Key('copy-official-info-btn')));
      await tester.pumpAndSettle();

      expect(
        copiedText,
        contains('Data gempa MAGMA: Belum tersedia saat ini.'),
      );
      expect(copiedText, contains('Sumber data: Belum tersedia'));
      expect(copiedText, contains('Waktu pengambilan data: Belum diketahui'));
      expect(copiedText, isNot(contains('terbaru')));
      expect(copiedText, contains('Disclaimer:'));
    },
  );

  testWidgets(
    'handles HTTP 200 payload with null MAGMA data without getting stuck loading',
    (WidgetTester tester) async {
      _usePhoneViewport(tester);
      final MockClient client = MockClient((http.Request request) async {
        return http.Response(
          jsonEncode(<String, dynamic>{'data': null, 'metadata': null}),
          200,
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: KeluargaScreen(
              api: KorelasiApi(
                client: client,
                baseUrl: 'http://mock-backend:3000',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Jarak belum dapat dihitung karena koordinat gempa MAGMA belum tersedia.',
        ),
        findsOneWidget,
      );
      expect(find.text('Data gempa MAGMA gagal dimuat.'), findsOneWidget);
      expect(
        find.textContaining('Data gempa MAGMA belum tersedia saat ini.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('uses Flutter Clipboard and reports copy failures', (
    WidgetTester tester,
  ) async {
    _usePhoneViewport(tester);
    String? clipboardPayload;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall call) async {
        if (call.method == 'Clipboard.setData') {
          clipboardPayload =
              (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    final MockClient client = MockClient((http.Request request) async {
      return http.Response(jsonEncode(_magmaResponse()), 200);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: KeluargaScreen(
            api: KorelasiApi(
              client: client,
              baseUrl: 'http://mock-backend:3000',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('copy-official-info-btn')));
    await tester.tap(find.byKey(const Key('copy-official-info-btn')));
    await tester.pumpAndSettle();
    expect(
      clipboardPayload,
      contains('ANALISIS GEOLOGI KEJADIAN GEMPA BUMI JAWA BARAT'),
    );

    // Also verify failure SnackBar when clipboard throws.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: KeluargaScreen(
            api: KorelasiApi(
              client: client,
              baseUrl: 'http://mock-backend:3000',
            ),
            copyToClipboard: (String _) async {
              throw PlatformException(code: 'clipboard_error');
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('copy-official-info-btn')));
    await tester.tap(find.byKey(const Key('copy-official-info-btn')));
    await tester.pumpAndSettle();
    expect(find.text('Gagal menyalin informasi ke clipboard.'), findsOneWidget);
  });
}
