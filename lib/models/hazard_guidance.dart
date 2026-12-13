import 'package:geosense_korelasi/models/geohazard_models.dart';

/// Radius (km) dari lokasi laporan gerakan tanah yang dianggap "dekat" di UI.
/// MAGMA tidak memberi radius bahaya untuk gerakan tanah, ini ambang aplikasi; ubah sesuai kebutuhan.
const double kGroundMovementAlertRadiusKm = 5.0;

enum GuidanceTone { danger, safe, info, caution, neutral }

/// Isi kartu "Respons Utama" + instruksi di ConditionsAction untuk satu konteks.
class HazardGuidance {
  final String label;
  final String title;
  final String badge;
  final GuidanceTone tone;
  final String instruction;

  /// Ada gempa aktif (bukan tsunami) tetapi pengguna belum memilih posisi di Guard Alert.
  final bool needsPosition;

  const HazardGuidance({
    required this.label,
    required this.title,
    required this.badge,
    required this.tone,
    required this.instruction,
    this.needsPosition = false,
  });

  // ───────────────────────── GEMPA (termasuk tsunami) ─────────────────────────

  /// [position]: 0 = belum dipilih, 1 = di dalam ruangan, 2 = di luar ruangan.
  /// Posisi hanya dipilih lewat halaman Guard Alert.
  static HazardGuidance quake(
    GeohazardSnapshot? s, {
    required int position,
    String? error,
  }) {
    if (s == null) return _noData(error);

    final q = s.primaryQuake;
    if (q == null) {
      if (s.unavailable.contains('gempa_bumi')) return _unavailable('gempa bumi');
      return _safe(
        'Tidak ada gempa bumi dalam radius ${fmtNum(s.query.quakeRadiusKm)} km '
        'dari Anda dalam ${fmtNum(s.query.quakeMaxAgeHours)} jam terakhir '
        '(data MAGMA). Tetap waspada dan kenali jalur evakuasi di sekitar Anda.',
      );
    }

    // Tsunami: digabung ke konteks gempa dan TIDAK menanyakan posisi.
    if (s.tsunami) {
      return const HazardGuidance(
        label: 'RESPONS UTAMA TSUNAMI',
        title: 'Tsunami: Segera ke Dataran Tinggi',
        badge: 'TSUNAMI',
        tone: GuidanceTone.danger,
        instruction: tsunamiInstruction,
      );
    }

    switch (position) {
      case 1:
        return const HazardGuidance(
          label: 'RESPONS UTAMA SAAT GUNCANGAN',
          title: 'Berlindung di Kolong Meja / Kasur',
          badge: 'DROP-COVER-HOLD',
          tone: GuidanceTone.danger,
          instruction: 'Jangan berlari keluar saat guncangan aktif. Lindungi kepala di '
              'kolong meja/kasur kokoh; keluar ke lapangan hanya setelah getaran berhenti.',
        );
      case 2:
        return const HazardGuidance(
          label: 'RESPONS UTAMA SAAT INI',
          title: 'Merunduk di Area Terbuka',
          badge: 'MERUNDUK',
          tone: GuidanceTone.info,
          instruction: 'Menjauh dari bangunan, kaca, tiang listrik, dan papan reklame. '
              'Merunduk dan lindungi kepala serta leher di area terbuka sampai '
              'guncangan berhenti. Jauhi tebing dan lereng.',
        );
      default:
        return const HazardGuidance(
          label: 'RESPONS UTAMA SAAT INI',
          title: 'Menunggu Pilihan Posisi',
          badge: 'BELUM DIPILIH',
          tone: GuidanceTone.caution,
          instruction: 'Gempa terdeteksi di sekitar Anda. Buka Guard Alert lalu pilih posisi '
              'Anda (di dalam atau di luar ruangan) untuk mendapatkan langkah '
              'perlindungan yang tepat.',
          needsPosition: true,
        );
    }
  }

  static const String tsunamiInstruction =
      'Lindungi diri selama guncangan. Begitu getaran berhenti, segera menjauhi pantai '
      'dan muara sungai menuju dataran tinggi atau gedung evakuasi vertikal. Jangan '
      'menunggu sirine, dan jangan kembali ke pesisir sebelum otoritas menyatakan aman.';

  // ───────────────────────── GUNUNG API ─────────────────────────

  static HazardGuidance volcano(GeohazardSnapshot? s, {String? error}) {
    if (s == null) return _noData(error);

    final v = s.primaryVolcano;
    if (v == null) {
      if (s.unavailable.contains('gunung_api')) return _unavailable('gunung api');
      return _safe(
        'Tidak ada gunung api berstatus ${volcanoStatusName(s.query.volcanoMinStatus)} atau lebih '
        'tinggi dalam radius ${fmtNum(s.query.volcanoRadiusKm)} km dari Anda (data MAGMA).',
      );
    }

    final radius = parseRadiusKm(v.rekomendasi);
    final dist = v.distanceKm;
    final inside = radius != null && dist <= radius;

    final String title;
    final String badge;
    final GuidanceTone tone;
    final String response;

    if (radius == null) {
      title = fmtKm(dist);
      badge = v.status >= 3 ? 'IKUTI REKOMENDASI' : 'WASPADA';
      tone = v.status >= 3 ? GuidanceTone.danger : GuidanceTone.caution;
      response = 'Radius bahaya tidak tercantum pada rekomendasi MAGMA. Ikuti rekomendasi '
          'PVMBG untuk ${v.statusLabel}, jauhi bantaran sungai yang berhulu di gunung '
          '(potensi lahar), dan siapkan masker serta tas siaga.';
    } else if (inside) {
      title = '${fmtKm(dist)} (Dalam Radius ${fmtNum(radius)} km)';
      badge = 'EVAKUASI MENJAUH';
      tone = GuidanceTone.danger;
      response = 'Segera tinggalkan zona bahaya mengikuti rute evakuasi resmi. Jauhi '
          'bantaran sungai yang berhulu di gunung (potensi lahar) dan gunakan masker '
          'atau kain basah untuk melindungi pernapasan dari abu.';
    } else {
      title = '${fmtKm(dist)} (Di Luar Radius ${fmtNum(radius)} km)';
      badge = 'ZONA LEBIH AMAN';
      tone = GuidanceTone.safe;
      response = 'Anda berada di luar radius bahaya yang tercantum. Tetap siaga, jauhi '
          'bantaran sungai yang berhulu di gunung, siapkan masker dan tas siaga, serta '
          'pantau arahan resmi.';
    }

    final rek = _excerpt(v.rekomendasi, 220);
    return HazardGuidance(
      label: 'JARAK KE KAWAH G. ${v.nama.toUpperCase()} • ${v.statusLabel.toUpperCase()}',
      title: title,
      badge: badge,
      tone: tone,
      instruction: rek.isEmpty ? response : '$response\n\nRekomendasi PVMBG: $rek',
    );
  }

  // ───────────────────────── GERAKAN TANAH ─────────────────────────

  static HazardGuidance groundMovement(GeohazardSnapshot? s, {String? error}) {
    if (s == null) return _noData(error);

    final g = s.primaryGroundMovement;
    if (g == null) {
      if (s.unavailable.contains('gerakan_tanah')) return _unavailable('gerakan tanah');
      return _safe(
        'Tidak ada laporan gerakan tanah dalam radius ${fmtNum(s.query.groundMovementRadiusKm)} km '
        'dari Anda dalam ${fmtNum(s.query.groundMovementMaxAgeHours)} jam terakhir (data MAGMA).',
      );
    }

    final dist = g.distanceKm;
    final inside = dist <= kGroundMovementAlertRadiusKm;
    final radiusText = fmtNum(kGroundMovementAlertRadiusKm);

    final response = inside
        ? 'Hindari jalur lembah dan kaki tebing curam (>25°). Bergerak menyamping (lateral) '
            'menjauhi jalur luncuran menuju titik kumpul datar yang aman. Jangan berteduh '
            'di bawah tebing tanah atau pohon besar yang miring.'
        : 'Lokasi kejadian berada di luar radius $radiusText km dari Anda. Hindari lereng dan '
            'kaki tebing curam, waspadai hujan lebat yang dapat memicu longsor susulan, dan '
            'ikuti arahan BPBD setempat.';

    final rek = _excerpt(g.rekomendasi ?? '', 220);
    return HazardGuidance(
      label: 'JARAK KE LOKASI GERAKAN TANAH',
      title: '${fmtKm(dist)} (${inside ? 'Dalam' : 'Di Luar'} Radius $radiusText km)',
      badge: inside ? 'MENJAUH LATERAL' : 'ZONA LEBIH AMAN',
      tone: inside ? GuidanceTone.danger : GuidanceTone.safe,
      instruction: rek.isEmpty ? response : '$response\n\nRekomendasi PVMBG: $rek',
    );
  }

  // ───────────────────────── KEADAAN UMUM ─────────────────────────

  static HazardGuidance _safe(String instruction) => HazardGuidance(
        label: 'RESPONS UTAMA SAAT INI',
        title: 'Aman',
        badge: 'AMAN',
        tone: GuidanceTone.safe,
        instruction: instruction,
      );

  static HazardGuidance _noData(String? error) => HazardGuidance(
        label: 'RESPONS UTAMA SAAT INI',
        title: error != null ? 'Data tidak tersedia' : 'Memuat data…',
        badge: error != null ? 'TIDAK ADA DATA' : 'MEMUAT',
        tone: GuidanceTone.neutral,
        instruction: error ??
            'Mengambil data terbaru dari MAGMA Indonesia untuk lokasi Anda.',
      );

  /// Sumber gagal dimuat: JANGAN menyebut aman.
  static HazardGuidance _unavailable(String name) => HazardGuidance(
        label: 'RESPONS UTAMA SAAT INI',
        title: 'Data belum tersedia',
        badge: 'TIDAK ADA DATA',
        tone: GuidanceTone.neutral,
        instruction: 'Data $name dari MAGMA sedang tidak dapat dimuat. Ini bukan berarti '
            'aman; pantau kanal resmi PVMBG/BMKG dan coba lagi beberapa saat lagi.',
      );
}

// ───────────────────────── UTIL ─────────────────────────

String volcanoStatusName(int status) {
  switch (status) {
    case 4:
      return 'Awas';
    case 3:
      return 'Siaga';
    case 2:
      return 'Waspada';
    default:
      return 'Normal';
  }
}

/// 4.2 -> "4,2"; 5.0 -> "5".
String fmtNum(double v) =>
    (v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1))
        .replaceAll('.', ',');

/// 4.23 -> "4,2 km"; 83 -> "83 km".
String fmtKm(double km) {
  final t = km < 100 ? km.toStringAsFixed(1) : km.toStringAsFixed(0);
  return '${t.replaceAll('.', ',')} km';
}

String fmtMagnitude(double m) => m.toStringAsFixed(1).replaceAll('.', ',');

/// Hapus tag HTML sederhana dan rapikan spasi.
String stripHtml(String input) => input
    .replaceAll(RegExp(r'<[^>]*>'), ' ')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&amp;', '&')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

String _excerpt(String html, int max) {
  final t = stripHtml(html);
  if (t.length <= max) return t;
  return '${t.substring(0, max).trimRight()}…';
}

/// Mengambil radius (km) terjauh yang disebut pada rekomendasi MAGMA (mis. "sejauh 5 km").
/// Memakai nilai terjauh agar kesalahan selalu ke sisi aman. Null bila tidak ada angka.
double? parseRadiusKm(String rekomendasi) {
  final text = stripHtml(rekomendasi);
  final re = RegExp(r'(\d+(?:[.,]\d+)?)\s*(?:km|kilometer)\b', caseSensitive: false);
  double? best;
  for (final m in re.allMatches(text)) {
    final v = double.tryParse(m.group(1)!.replaceAll(',', '.'));
    if (v == null || v <= 0 || v > 30) continue;
    if (best == null || v > best) best = v;
  }
  return best;
}
