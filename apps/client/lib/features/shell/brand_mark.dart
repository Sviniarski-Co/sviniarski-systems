import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/brand.dart';

/// Emblemat + nazwa marki. W trybie wysokiego kontrastu emblemat
/// jest wyświetlany na jasnym tle, aby pozostał czytelny.
class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.size = 40,
    this.showText = true,
    this.showMotto = false,
    this.onDarkBackground = false,
  });

  final double size;
  final bool showText;
  final bool showMotto;

  /// Wymusza jasną podkładkę pod emblematem (np. na granatowym nagłówku).
  final bool onDarkBackground;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<BrandTokens>()!;
    final isLight = Theme.of(context).brightness == Brightness.light;

    Widget emblem = Image.asset(
      'assets/brand/emblem.png',
      height: size,
      semanticLabel: 'Sviniarski Systems',
    );
    if (!isLight || tokens.isHighContrast || onDarkBackground) {
      emblem = Container(
        padding: EdgeInsets.all(size * 0.12),
        decoration: BoxDecoration(
          color: tokens.isHighContrast ? Brand.hcYellow : Colors.white,
          borderRadius: BorderRadius.circular(size * 0.28),
        ),
        child: Image.asset('assets/brand/emblem.png', height: size * 0.76),
      );
    }

    if (!showText) return emblem;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        emblem,
        SizedBox(width: size * 0.3),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sviniarski',
              style: GoogleFonts.libreCaslonText(
                fontSize: size * 0.5,
                height: 1.0,
                fontWeight: FontWeight.w700,
                color: tokens.brandText,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              showMotto ? 'innovations for all generations' : 'SYSTEMS',
              style: TextStyle(
                fontSize: size * 0.22,
                letterSpacing: showMotto ? 0.6 : size * 0.09,
                fontWeight: FontWeight.w500,
                color: tokens.isHighContrast
                    ? Brand.hcYellow
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
