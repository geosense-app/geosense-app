import 'package:material_ui/material_ui.dart';
import 'package:geosense_korelasi/components/radar/context_config.dart';

/// Bagian hitam: judul kecil, headline, deskripsi, tombol aksi, dan maskot.
/// Latar memakai [ContextAssets.background].
class ContextHeroCard extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final String mascotAsset;
  final VoidCallback onCtaTap;

  const ContextHeroCard({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.mascotAsset,
    required this.onCtaTap,
  });

  static const _cyan = Color(0xFF4FC3F7);
  static const _cta = Color(0xFF6CC7F7);

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Latar gambar (fallback gradien bila aset belum terdaftar).
        Positioned.fill(
          child: Image.asset(
            ContextAssets.background,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF111111), Color(0xFF1B1214), Color(0xFF7A0C14)],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 46),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      eyebrow,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                        color: _cyan,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 26,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14.5,
                        height: 1.35,
                        color: Color(0xFFE6E0E0),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Material(
                      color: _cta,
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: onCtaTap,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          child: Text(
                            '$ctaLabel  →',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0B1A24),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              _MascotBox(asset: mascotAsset),
            ],
          ),
        ),
      ],
    );
  }
}

class _MascotBox extends StatelessWidget {
  final String asset;
  const _MascotBox({required this.asset});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 112,
      height: 112,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0x1FFFFFFF),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0x33FFFFFF)),
      ),
      child: Image.asset(
        asset,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const Icon(
          Icons.image_not_supported_outlined,
          color: Color(0x66FFFFFF),
        ),
      ),
    );
  }
}
