import 'package:geosense_korelasi/models/geohazard_models.dart';
import 'package:geosense_korelasi/models/hazard_guidance.dart';

/// Isi satu halaman Guard Alert.
class DisasterAlert {
  final String key;
  final HazardType type;
  final bool tsunami;
  final String chipLabel;
  final String title;
  final String description;
  final List<String> actions;

  /// Urutan tampil: makin besar makin darurat.
  final int score;

  const DisasterAlert._({
    required this.key,
    required this.type,
    required this.chipLabel,
    required this.title,
    required this.description,
    required this.actions,
    required this.score,
    this.tsunami = false,
  });

  /// Halaman perlu menampilkan tombol posisi (dalam/luar ruangan): hanya gempa non-tsunami.
  bool get asksPosition => type == HazardType.gempa && !tsunami;

  /// [position]: 0 belum dipilih, 1 dalam ruangan, 2 luar ruangan.
  factory DisasterAlert.fromQuake(
    NearbyEarthquake q, {
    required int position,
    int otherCount = 0,
  }) {
    final m = fmtMagnitude(q.magnitude);
    final others = otherCount > 0 ? ' (+$otherCount gempa lain di sekitar Anda)' : '';
    final base = 'Terdeteksi guncangan M$m. ${q.lokasi}. '
        '${fmtKm(q.distanceKm)} dari Anda, kedalaman ${fmtNum(q.kedalaman)} km, '
        '${q.localDatetime} ${q.timeZone}.$others';

    if (q.berpotensiTsunami) {
      return DisasterAlert._(
        key: q.dedupeKey,
        type: HazardType.gempa,
        tsunami: true,
        chipLabel: 'Gempa M$m + Tsunami',
        title: 'PERINGATAN GEMPA & TSUNAMI',
        description: '$base Gempa ini berpotensi menimbulkan tsunami.',
        actions: const [
          'Lindungi diri selama guncangan (Drop-Cover-Hold), jangan berlari keluar saat bumi masih bergetar.',
          'Setelah guncangan berhenti, segera menjauhi pantai dan muara sungai menuju dataran tinggi. Jangan menunggu sirine atau peringatan lanjutan.',
          'Tetap di tempat aman dan jangan kembali ke pesisir sampai otoritas menyatakan situasi aman.',
        ],
        score: 100,
      );
    }

    final List<String> actions;
    switch (position) {
      case 1:
        actions = const [
          'Jangan berlari keluar saat guncangan aktif. Berlindung di kolong meja/kasur yang kokoh (Drop-Cover-Hold).',
          'Jauhi jendela kaca, cermin, dan lemari tinggi.',
          'Setelah getaran berhenti, keluar menuju lapangan terbuka menjauhi bangunan dan tebing.',
        ];
        break;
      case 2:
        actions = const [
          'Merunduk dan lindungi kepala serta leher di area terbuka.',
          'Jauhi bangunan, kaca, tiang listrik, papan reklame, dan benda yang berpotensi roboh.',
          'Jauhi tebing dan lereng. Jika berada di pesisir dan guncangan terasa kuat atau lama, segera menuju tempat yang lebih tinggi.',
        ];
        break;
      default:
        actions = const [
          'Jika di dalam ruangan: berlindung di kolong meja/kasur kokoh (Drop-Cover-Hold), jangan berlari keluar.',
          'Jika di luar ruangan: merunduk di area terbuka, jauhi bangunan, kaca, dan tiang listrik.',
          'Pilih posisi Anda di bawah untuk mendapatkan langkah yang lebih tepat.',
        ];
    }

    final score = switch (q.notification.level) {
      HazardLevel.tinggi => 60,
      HazardLevel.sedang => 40,
      HazardLevel.rendah => 20,
    };
    return DisasterAlert._(
      key: q.dedupeKey,
      type: HazardType.gempa,
      chipLabel: 'Gempa M$m',
      title: 'PERINGATAN GEMPA',
      description: base,
      actions: actions,
      score: score,
    );
  }

  factory DisasterAlert.fromVolcano(NearbyVolcano v) {
    final rek = stripHtml(v.rekomendasi);
    final rekShort = rek.length > 220 ? '${rek.substring(0, 220).trimRight()}…' : rek;
    final score = v.status >= 4 ? 90 : (v.status == 3 ? 70 : 30);
    return DisasterAlert._(
      key: v.dedupeKey,
      type: HazardType.gunungApi,
      chipLabel: 'G. ${v.nama}',
      title: 'PERINGATAN GUNUNG API: ${v.nama.toUpperCase()}',
      description: 'Gunung ${v.nama} berstatus ${v.statusLabel}, ${fmtKm(v.distanceKm)} dari Anda.'
          '${v.tanggalLaporan.isEmpty ? '' : ' Laporan terakhir: ${v.tanggalLaporan}.'}'
          '${rekShort.isEmpty ? '' : ' Rekomendasi PVMBG: $rekShort'}',
      actions: const [
        'Segera menjauh dari bantaran sungai dan jembatan aliran lahar.',
        'Ikuti rute evakuasi resmi menuju area aman yang ditetapkan BPBD/PVMBG.',
        'Gunakan masker basah / kain untuk melindungi pernapasan dari abu.',
      ],
      score: score,
    );
  }

  factory DisasterAlert.fromGroundMovement(NearbyGroundMovement g, {int otherCount = 0}) {
    final lokasi = [
      if (g.kelurahan.isNotEmpty) 'Kelurahan ${_cap(g.kelurahan)}',
      if (g.kecamatan.isNotEmpty) 'Kecamatan ${_cap(g.kecamatan)}',
      if (g.kabupatenKota.isNotEmpty) _cap(g.kabupatenKota),
    ].join(', ');
    final others = otherCount > 0 ? ' (+$otherCount laporan lain di sekitar Anda)' : '';
    final score = switch (g.notification.level) {
      HazardLevel.tinggi => 55,
      HazardLevel.sedang => 35,
      HazardLevel.rendah => 15,
    };
    return DisasterAlert._(
      key: g.dedupeKey,
      type: HazardType.gerakanTanah,
      chipLabel: 'Gerakan Tanah',
      title: 'PERINGATAN GERAKAN TANAH',
      description: 'Terjadi pergerakan tanah${lokasi.isEmpty ? '' : ' di $lokasi'}. '
          '${fmtKm(g.distanceKm)} dari Anda, ${g.localDatetime} ${g.timeZone}.$others',
      actions: const [
        'Bergerak menyamping (lateral) menjauhi jalur luncuran tebing.',
        'Jangan berteduh di bawah tebing tanah atau pohon besar miring.',
        'Menuju titik kumpul datar yang aman terdekat.',
      ],
      score: score,
    );
  }
}

/// "kota bandung" / "KOTA BANDUNG" -> "Kota Bandung"
String _cap(String s) => s
    .trim()
    .split(RegExp(r'\s+'))
    .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1).toLowerCase())
    .join(' ');
