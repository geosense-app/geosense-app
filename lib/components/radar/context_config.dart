import 'package:material_ui/material_ui.dart';
import 'package:geosense_korelasi/models/geohazard_models.dart';
import 'package:geosense_korelasi/models/hazard_guidance.dart';

/// Path aset. Daftarkan folder ini di pubspec.yaml (lihat catatan di bawah).
class ContextAssets {
  ContextAssets._();

  static const background = 'assets/images/mascot/background_card/black.jpeg';
  static const seismik = 'assets/images/mascot/gerakan-mascot/menunduk.png';
  static const gunungApi = 'assets/images/mascot/gerakan-mascot/lari.png';
  static const gerakLateral = 'assets/images/mascot/gerakan-mascot/peringatan_bahaya.png';
}

/// Teks & aset statis untuk satu konteks (0 gempa, 1 gunung api, 2 gerak lateral).
class ContextSpec {
  final String tileLabel;
  final IconData icon;
  final String mascot;
  final String ctaLabel;

  /// Isi hero saat ada kejadian.
  final String title;
  final String subtitle;

  /// Isi hero saat tidak ada kejadian.
  final String idleTitle;
  final String idleSubtitle;

  const ContextSpec({
    required this.tileLabel,
    required this.icon,
    required this.mascot,
    required this.ctaLabel,
    required this.title,
    required this.subtitle,
    required this.idleTitle,
    required this.idleSubtitle,
  });

  static const List<ContextSpec> all = [
    ContextSpec(
      tileLabel: 'Seismik',
      icon: Icons.show_chart_rounded,
      mascot: ContextAssets.seismik,
      ctaLabel: 'Cek Peta',
      title: 'Lindungi Diri Saat Guncangan',
      subtitle:
          'Berlindung di kolong meja kokoh. Tunggu getaran reda sebelum keluar ruangan.',
      idleTitle: 'Tetap Siaga Gempa',
      idleSubtitle:
          'Kenali kolong meja kokoh dan jalur keluar di sekitar Anda sebelum guncangan datang.',
    ),
    ContextSpec(
      tileLabel: 'Gunung Api',
      icon: Icons.change_history_rounded,
      mascot: ContextAssets.gunungApi,
      ctaLabel: 'Lihat Rute',
      title: 'Evakuasi Ke Dataran Tinggi',
      subtitle:
          'Jalur aliran lahar diblokir. Ikuti rute aman menjauhi radius puncak.',
      idleTitle: 'Gunung Api Terpantau Aman',
      idleSubtitle:
          'Tidak ada gunung api berstatus tinggi di sekitar Anda. Tetap pantau rekomendasi PVMBG.',
    ),
    ContextSpec(
      tileLabel: 'Gerak Lateral',
      icon: Icons.water_drop_outlined,
      mascot: ContextAssets.gerakLateral,
      ctaLabel: 'Jalur Lateral',
      title: 'Bergerak Menyamping Jauhi Tebing',
      subtitle:
          'Hindari alur lembah & tebing curam >25°. Bergerak ke arah Posko Aman.',
      idleTitle: 'Lereng Terpantau Aman',
      idleSubtitle:
          'Belum ada laporan gerakan tanah di sekitar Anda. Waspadai hujan lebat di area lereng.',
    ),
  ];
}

/// Teks dinamis yang bergantung pada data terbaru [GeohazardSnapshot].
class ContextStatus {
  ContextStatus._();

  /// Apakah ada kejadian aktif untuk konteks [index].
  static bool isActive(int index, GeohazardSnapshot? s) {
    if (s == null) return false;
    switch (index) {
      case 1:
        return s.primaryVolcano != null;
      case 2:
        return s.primaryGroundMovement != null;
      default:
        return s.primaryQuake != null;
    }
  }

  /// Judul kecil di atas hero, mis. "GEMPA AKTIF • BERLINDUNG".
  static String eyebrow(int index, GeohazardSnapshot? s) {
    switch (index) {
      case 1:
        final v = s?.primaryVolcano;
        if (v == null) return 'TIDAK ADA ERUPSI • TETAP SIAGA';
        return 'ERUPSI LEVEL ${_roman(v.status)} • MENJAUH';
      case 2:
        if (s?.primaryGroundMovement == null) {
          return 'TIDAK ADA LONGSOR • TETAP SIAGA';
        }
        return 'LERENG CURAM • GERAK LATERAL';
      default:
        final q = s?.primaryQuake;
        if (q == null) return 'TIDAK ADA GEMPA • TETAP SIAGA';
        return s!.tsunami
            ? 'GEMPA AKTIF • POTENSI TSUNAMI'
            : 'GEMPA AKTIF • BERLINDUNG';
    }
  }

  /// Teks kecil di bawah label pada tombol konteks.
  static String tileSubtitle(int index, GeohazardSnapshot? s) {
    if (s == null) return '—';
    switch (index) {
      case 1:
        final v = s.primaryVolcano;
        return v == null ? 'Aman' : 'Level ${_roman(v.status)}';
      case 2:
        final g = s.primaryGroundMovement;
        return g == null ? 'Aman' : fmtKm(g.distanceKm);
      default:
        final q = s.primaryQuake;
        return q == null
            ? 'Aman'
            : 'M ${fmtMagnitude(q.magnitude)} • ${fmtKm(q.distanceKm)}';
    }
  }

  static String _roman(int status) {
    switch (status) {
      case 4:
        return 'IV';
      case 3:
        return 'III';
      case 2:
        return 'II';
      default:
        return 'I';
    }
  }
}
