import '../models/korelasi_response.dart';

String formatOfficialShareText({
  required String personalMessage,
  required GempaKorelasi? gempa,
  required MetadataKorelasi? metadata,
}) {
  final StringBuffer buffer = StringBuffer();
  final String trimmedMessage = personalMessage.trim();

  buffer.writeln('INFO RESMI GEOSENSE UNTUK DIBAGIKAN');

  if (trimmedMessage.isNotEmpty) {
    buffer.writeln();
    buffer.writeln('Pesan pribadi:');
    buffer.writeln(trimmedMessage);
  }

  buffer.writeln();
  if (gempa != null) {
    buffer.writeln('Data gempa MAGMA:');
    buffer.writeln('Judul: ${gempa.judul}');
    buffer.writeln('Magnitudo: ${gempa.magnitude}');
    buffer.writeln('Kedalaman: ${gempa.kedalaman} km');
    buffer.writeln('Waktu kejadian: ${gempa.localDateTime} ${gempa.timeZone}');
    buffer.writeln('Lokasi: ${gempa.lokasi}');
    buffer.writeln('Wilayah terdekat: ${gempa.kotaTerdekat}');
    buffer.writeln(
      'Koordinat episenter: ${gempa.latitude}, ${gempa.longitude}',
    );
    buffer.writeln(
      'Berpotensi tsunami: ${gempa.berpotensiTsunami ? 'Ya' : 'Tidak'}',
    );
    if (gempa.intensitas != null &&
        gempa.intensitas.toString().trim().isNotEmpty) {
      buffer.writeln('Intensitas: ${gempa.intensitas}');
    }
    if (gempa.deskripsiTeks.trim().isNotEmpty) {
      buffer.writeln('Deskripsi: ${gempa.deskripsiTeks}');
    }
    if (gempa.rekomendasiTeks.trim().isNotEmpty) {
      buffer.writeln('Rekomendasi MAGMA:');
      buffer.writeln(gempa.rekomendasiTeks);
    }
    if (gempa.sumberUrl.trim().isNotEmpty) {
      buffer.writeln('Tautan sumber: ${gempa.sumberUrl}');
    }
  } else {
    buffer.writeln('Data gempa MAGMA: Belum tersedia saat ini.');
  }

  final String sourceText =
      metadata != null && metadata.sumber.trim().isNotEmpty
      ? metadata.sumber
      : 'Belum tersedia';
  final String fetchedAtText =
      metadata != null && metadata.fetchedAt.trim().isNotEmpty
      ? _formatFetchedAt(metadata.fetchedAt)
      : 'Belum diketahui';

  buffer.writeln();
  buffer.writeln('Sumber data: $sourceText');
  buffer.writeln('Waktu pengambilan data: $fetchedAtText');
  if (metadata?.stale == true) {
    buffer.writeln(
      'Catatan pembaruan: Menampilkan data tersimpan terakhir (gagal memperbarui dari sumber).',
    );
  }

  buffer.writeln();
  if (metadata != null && metadata.disclaimer.trim().isNotEmpty) {
    buffer.writeln('Catatan sumber: ${metadata.disclaimer}');
  }
  buffer.write(
    'Disclaimer: Informasi ini hanya untuk dibagikan sebagai rujukan ringkas, '
    'bukan penilaian keselamatan pribadi atau titik pantau, dan bukan pengganti '
    'informasi atau peringatan resmi dari PVMBG/BMKG.',
  );

  return buffer.toString();
}

String _formatFetchedAt(String rawValue) {
  final DateTime? parsed = DateTime.tryParse(rawValue);
  if (parsed == null) return rawValue;
  final DateTime local = parsed.toLocal();
  String twoDigits(int number) => number.toString().padLeft(2, '0');
  final String formattedLocal =
      '${twoDigits(local.day)}-${twoDigits(local.month)}-${local.year} '
      '${twoDigits(local.hour)}:${twoDigits(local.minute)}:${twoDigits(local.second)}';
  return '$formattedLocal ($rawValue)';
}
