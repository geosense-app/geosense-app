import 'package:material_ui/material_ui.dart';

import '../models/korelasi_response.dart';

class KartuGempa extends StatelessWidget {
  const KartuGempa({Key? key, required this.gempa, required this.onOpenSource})
    : super(key: key);

  final GempaKorelasi gempa;
  final VoidCallback onOpenSource;

  @override
  Widget build(BuildContext context) {
    const Color ink = Color(0xFF21191B);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE6E2E3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            gempa.judul,
            style: const TextStyle(
              color: ink,
              fontSize: 17,
              height: 1.3,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          _detail('Magnitudo', gempa.magnitude.toString()),
          _detail('Kedalaman', '${gempa.kedalaman} km'),
          _detail('Waktu kejadian', '${gempa.localDateTime} ${gempa.timeZone}'),
          _detail('Lokasi', gempa.lokasi),
          _inlineDetail(
            'Berpotensi tsunami: ${gempa.berpotensiTsunami ? 'Ya' : 'Tidak'}',
          ),
          _detail(
            'Intensitas',
            gempa.intensitas?.toString() ?? 'Tidak ada data',
          ),
          const SizedBox(height: 4),
          Material(
            color: Colors.white,
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 12),
              title: const Text(
                'Rekomendasi dari MAGMA',
                style: TextStyle(
                  color: ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    gempa.rekomendasiTeks,
                    style: const TextStyle(
                      color: Color(0xFF5F5A5D),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onOpenSource,
              icon: const Icon(Icons.open_in_new),
              label: const Text('Lihat di MAGMA'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF777477),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF21191B),
              fontSize: 14,
              height: 1.35,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _inlineDetail(String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Text(
        value,
        style: const TextStyle(
          color: Color(0xFF21191B),
          fontSize: 14,
          height: 1.35,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
