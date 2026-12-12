// Holds validated offline guidance scenarios and their source attribution.
class PanduanSkenario {
  const PanduanSkenario({
    required this.id,
    required this.judul,
    required this.badge,
    required this.langkah,
    required this.sumber,
    required this.terakhirDitinjau,
  });

  final String id;
  final String judul;
  final String badge;
  final List<LangkahPanduan> langkah;
  final SumberPanduan sumber;
  final String terakhirDitinjau;
}

class LangkahPanduan {
  const LangkahPanduan({
    required this.urutan,
    required this.judul,
    required this.teks,
  });

  final int urutan;
  final String judul;
  final String teks;
}

class SumberPanduan {
  const SumberPanduan({
    required this.nama,
    required this.url,
    required this.tanggalAkses,
  });

  final String nama;
  final String url;
  final String tanggalAkses;
}
