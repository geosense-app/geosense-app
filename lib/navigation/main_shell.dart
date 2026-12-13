import 'package:material_ui/material_ui.dart';
import 'package:new_app/components/bar/bottom_navbar.dart';
import 'package:new_app/pages/coming_soon/main.dart';
import 'package:new_app/pages/feed/main.dart';
import 'package:new_app/pages/radar/main.dart';

/// Kerangka navigasi utama: BottomNavbar + halaman per tab.
/// Urutan tab mengikuti BottomNavbar:
/// 0 Feed, 1 Korelasi, 2 Radar Utama, 3 Panduan, 4 Keluarga.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  static const int radarIndex = 2;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = MainShell.radarIndex; // halaman utama = Radar

  static const List<Widget> _pages = [
    Feed(),
    ComingSoonPage(title: 'Korelasi', icon: Icons.bolt),
    Radar(),
    ComingSoonPage(title: 'Panduan', icon: Icons.shield_outlined),
    ComingSoonPage(title: 'Keluarga', icon: Icons.people_outline),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack menjaga state tiap tab (peta Radar tidak dibuat ulang).
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: BottomNavbar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}
