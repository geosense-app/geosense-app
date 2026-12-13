import 'package:material_ui/material_ui.dart';

import '../models/panduan.dart';

// Shows the selected guide's provenance and the required disclaimer.
class AttributionFooter extends StatelessWidget {
  const AttributionFooter({Key? key, required this.scenario}) : super(key: key);

  final PanduanSkenario scenario;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE6E2E3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sumber: ${scenario.sumber.nama}',
            style: const TextStyle(
              color: Color(0xFF21191B),
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'URL: ${scenario.sumber.url.isEmpty ? 'TODO' : scenario.sumber.url}',
            softWrap: true,
            style: const TextStyle(
              color: Color(0xFF5F5A5D),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tanggal akses: ${scenario.sumber.tanggalAkses}',
            style: const TextStyle(
              color: Color(0xFF5F5A5D),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Waktu pembaruan / terakhir ditinjau: '
            '${scenario.terakhirDitinjau}',
            style: const TextStyle(
              color: Color(0xFF5F5A5D),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Aplikasi ini bukan kanal peringatan resmi PVMBG',
            style: TextStyle(
              color: Color(0xFF5F5A5D),
              fontSize: 11,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
