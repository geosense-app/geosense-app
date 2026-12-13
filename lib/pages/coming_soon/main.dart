import 'package:material_ui/material_ui.dart';
import 'package:geosense_korelasi/components/bar/upper_navbar.dart';

/// Placeholder untuk tab yang belum dibuat (Korelasi, Panduan, Keluarga).
class ComingSoonPage extends StatelessWidget {
  const ComingSoonPage({super.key, required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const UpperNavbar(),
      backgroundColor: const Color(0xEEEEEEEE),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: const Color(0xFF9A9A9A)),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF444444),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Segera hadir',
              style: TextStyle(fontSize: 14, color: Color(0xFF858585)),
            ),
          ],
        ),
      ),
    );
  }
}
