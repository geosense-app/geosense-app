import 'package:material_ui/material_ui.dart';

/// Warna & gaya teks khusus halaman Feed.
class FeedColors {
  FeedColors._();

  static const surface = Colors.white;
  static const border = Color(0xFFE5E5E5);
  static const shadow = Color(0x14000000);

  static const textPrimary = Color(0xFF111111);
  static const textBody = Color(0xFF55504F);
  static const textMuted = Color(0xFF8A8484);

  static const badge = Color(0xFF8D1024); // sama dengan tombol Night Guard
  static const chipActive = Color(0xFF0B0B0B);
  static const chipInactive = Color(0xFFF1EDED);

  static const dateChipBg = Color(0xFFCFE6FA);
  static const dateChipText = Color(0xFF1B3A57);

  static const waveLine = Color(0xB3DCE8F2);
  static const sideTint = Color(0x8CF6EDEE);
}

class FeedTextStyles {
  FeedTextStyles._();

  static TextStyle mono({
    double size = 11,
    Color color = FeedColors.textMuted,
    FontWeight weight = FontWeight.w500,
  }) =>
      TextStyle(
        fontFamily: 'monospace',
        fontSize: size,
        color: color,
        fontWeight: weight,
        letterSpacing: 0.4,
      );

  static const headerTitle = TextStyle(
    fontFamily: 'Inter',
    fontSize: 18,
    fontWeight: FontWeight.w800,
    color: FeedColors.textPrimary,
    height: 1.2,
  );

  static const cardTitle = TextStyle(
    fontFamily: 'Inter',
    fontSize: 18,
    fontWeight: FontWeight.w800,
    color: FeedColors.textPrimary,
    height: 1.2,
  );

  static const body = TextStyle(
    fontFamily: 'Inter',
    fontSize: 14,
    color: FeedColors.textBody,
    height: 1.4,
  );

  static const chip = TextStyle(
    fontFamily: 'Inter',
    fontSize: 12.5,
    fontWeight: FontWeight.w700,
  );

  static const badge = TextStyle(
    fontFamily: 'Inter',
    fontSize: 10.5,
    fontWeight: FontWeight.w800,
    color: Colors.white,
    letterSpacing: 0.3,
  );
}
