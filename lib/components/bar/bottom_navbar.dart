import 'package:material_ui/material_ui.dart';

class BottomNavbar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const BottomNavbar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final List<IconData> icons = const [
    Icons.rss_feed,
    Icons.bolt,
    Icons.explore_outlined,
    Icons.shield_outlined,
    Icons.people_outline,
  ];

  final List<String> labels = const [
    'Feed',
    'Korelasi',
    'Radar Utama',
    'Panduan',
    'Keluarga',
  ];

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: onTap,
      type: BottomNavigationBarType.fixed,

      selectedItemColor: Colors.black,
      unselectedItemColor: Colors.grey,

      showUnselectedLabels: true,

      items: [
        const BottomNavigationBarItem(
          icon: Icon(Icons.rss_feed),
          label: 'Feed',
        ),

        const BottomNavigationBarItem(
          icon: Icon(Icons.bolt),
          label: 'Korelasi',
        ),

        BottomNavigationBarItem(
          // Background khusus Radar Utama
          icon: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: Colors.black,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.grey.shade200, width: 6),
            ),
            child: const Icon(
              Icons.explore_outlined,
              color: Colors.lightBlueAccent,
              size: 36,
            ),
          ),

          // Tetap sama ketika Radar sedang aktif
          activeIcon: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: Colors.black,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.grey.shade200, width: 6),
            ),
            child: const Icon(
              Icons.explore,
              color: Colors.lightBlueAccent,
              size: 36,
            ),
          ),

          label: 'Radar Utama',
        ),

        const BottomNavigationBarItem(
          icon: Icon(Icons.shield_outlined),
          label: 'Panduan',
        ),

        const BottomNavigationBarItem(
          icon: Icon(Icons.people_outline),
          label: 'Keluarga',
        ),
      ],
    );
  }
}
