import 'package:flutter/material.dart';

/// Displays the official FindMyStyle wordmark logo exported from `Final logo.pdf`.
/// Set [light] to true when rendering on dark plum (`#3B1E4A`) backgrounds.
class FindMyStyleWordmark extends StatelessWidget {
  final double height;
  final bool light;

  const FindMyStyleWordmark({
    super.key,
    this.height = 30,
    this.light = false,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      light
          ? 'assets/brand/findmystyle_logo_light.png'
          : 'assets/brand/findmystyle_logo.png',
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      semanticLabel: 'FindMyStyle',
    );
  }
}

/// Brand emblem widget backed by the official `Final app icon (F + scissors).pdf` artwork.
class VeeLogo extends StatelessWidget {
  final double size;
  final Color color;
  final Color accentColor;

  const VeeLogo({
    super.key,
    this.size = 44,
    this.color = const Color(0xFF3B1E4A),
    this.accentColor = const Color(0xFFC98B7C),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.24),
      child: Image.asset(
        'assets/brand/findmystyle_icon.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.high,
        semanticLabel: 'FindMyStyle Icon',
      ),
    );
  }
}

/// Rounded brand icon badge using the official FindMyStyle app icon (`#3B1E4A` + `#FAF5EF` + `#C98B7C`).
class BrandBadge extends StatelessWidget {
  final double size;
  final bool darkSurface;

  const BrandBadge({
    super.key,
    this.size = 44,
    this.darkSurface = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF3B1E4A),
        borderRadius: BorderRadius.circular(size * 0.26),
        border: Border.all(
          color: darkSurface
              ? const Color(0xFFC98B7C).withValues(alpha: 0.45)
              : const Color(0xFF3B1E4A).withValues(alpha: 0.14),
          width: size >= 48 ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: darkSurface ? 0.28 : 0.14),
            blurRadius: size >= 48 ? 20 : 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/brand/findmystyle_icon.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.high,
        semanticLabel: 'FindMyStyle App Icon',
      ),
    );
  }
}
