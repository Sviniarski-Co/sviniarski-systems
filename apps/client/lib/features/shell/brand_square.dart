import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/brand.dart';
import '../../l10n/gen/app_localizations.dart';
import 'brand_mark.dart';

/// Kwadratowa karta marki na dole bocznego menu: emblemat, nazwa i motto.
/// W wąskim menu (bez etykiet) zostaje sam emblemat.
class BrandSquare extends StatelessWidget {
  const BrandSquare({super.key, required this.extended});
  final bool extended;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<BrandTokens>()!;
    final size = extended ? 178.0 : 56.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(extended ? 16 : 12, 8, extended ? 16 : 12, 16),
      child: Semantics(
        button: true,
        label: 'Sviniarski Systems – ${l.navDashboard}',
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(extended ? 22 : 14),
            onTap: () => context.go('/'),
            child: Ink(
              width: size,
              height: size,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(extended ? 22 : 14),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: tokens.heroGradient,
                ),
                border: tokens.isHighContrast ? Border.all(color: Brand.hcYellow, width: 2) : null,
              ),
              child: extended
                  ? Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const BrandMark(size: 58, showText: false, onDarkBackground: true),
                          const SizedBox(height: 12),
                          Text(
                            'Sviniarski Systems',
                            textAlign: TextAlign.center,
                            textScaler: TextScaler.noScaling,
                            style: GoogleFonts.libreCaslonText(
                              color: tokens.onHero,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l.motto.toUpperCase(),
                            textAlign: TextAlign.center,
                            textScaler: TextScaler.noScaling,
                            style: TextStyle(
                              color: tokens.isHighContrast ? Brand.hcYellow : Brand.copper,
                              fontSize: 8.5,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w700,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    )
                  : const Center(child: BrandMark(size: 38, showText: false, onDarkBackground: true)),
            ),
          ),
        ),
      ),
    );
  }
}
