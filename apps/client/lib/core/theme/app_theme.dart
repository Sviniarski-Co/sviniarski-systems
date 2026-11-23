import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../settings/app_settings.dart';
import 'brand.dart';

/// Dodatkowe kolory marki dostępne przez `Theme.of(context).extension<BrandTokens>()`.
@immutable
class BrandTokens extends ThemeExtension<BrandTokens> {
  const BrandTokens({
    required this.heroGradient,
    required this.onHero,
    required this.brandText,
    required this.cardBorder,
    required this.isHighContrast,
  });

  final List<Color> heroGradient;
  final Color onHero;
  final Color brandText;
  final Color cardBorder;
  final bool isHighContrast;

  @override
  BrandTokens copyWith({
    List<Color>? heroGradient,
    Color? onHero,
    Color? brandText,
    Color? cardBorder,
    bool? isHighContrast,
  }) =>
      BrandTokens(
        heroGradient: heroGradient ?? this.heroGradient,
        onHero: onHero ?? this.onHero,
        brandText: brandText ?? this.brandText,
        cardBorder: cardBorder ?? this.cardBorder,
        isHighContrast: isHighContrast ?? this.isHighContrast,
      );

  @override
  BrandTokens lerp(BrandTokens? other, double t) {
    if (other == null) return this;
    return BrandTokens(
      heroGradient: [
        for (var i = 0; i < heroGradient.length; i++)
          Color.lerp(heroGradient[i], other.heroGradient[i], t)!,
      ],
      onHero: Color.lerp(onHero, other.onHero, t)!,
      brandText: Color.lerp(brandText, other.brandText, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      isHighContrast: t < 0.5 ? isHighContrast : other.isHighContrast,
    );
  }
}

enum _Variant { light, dark, black, highContrast }

abstract final class AppTheme {
  static ThemeData light(AppSettings s) =>
      _build(s.highContrast ? _Variant.highContrast : _Variant.light, s);

  /// Używany dla trybu ciemnego, a także czarnego (OLED).
  static ThemeData dark(AppSettings s) => _build(
        s.highContrast
            ? _Variant.highContrast
            : (s.themeMode == AppThemeMode.black ? _Variant.black : _Variant.dark),
        s,
      );

  static ThemeMode materialMode(AppSettings s) {
    if (s.highContrast) return ThemeMode.dark;
    return switch (s.themeMode) {
      AppThemeMode.system => ThemeMode.system,
      AppThemeMode.light => ThemeMode.light,
      AppThemeMode.dark || AppThemeMode.black => ThemeMode.dark,
    };
  }

  static Color _shade(Color c, double amount) =>
      Color.lerp(c, amount < 0 ? Colors.black : Colors.white, amount.abs())!;

  static Color _onColor(Color c) =>
      ThemeData.estimateBrightnessForColor(c) == Brightness.dark
          ? Colors.white
          : Colors.black;

  static ThemeData _build(_Variant v, AppSettings s) {
    final accent = s.accent.color;
    late final ColorScheme scheme;
    late final BrandTokens tokens;

    switch (v) {
      case _Variant.light:
        final primary = _shade(accent, -0.18); // ciemniej => kontrast AA z białym
        scheme = ColorScheme.fromSeed(
          seedColor: Brand.navy,
          brightness: Brightness.light,
        ).copyWith(
          primary: primary,
          onPrimary: _onColor(primary),
          secondary: Brand.navy,
          onSecondary: Colors.white,
          tertiary: Brand.steel,
          surface: const Color(0xFFFBFAF8),
          onSurface: Brand.navy,
          onSurfaceVariant: const Color(0xFF4F5B68),
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: const Color(0xFFF6F4F1),
          surfaceContainer: const Color(0xFFF1EEEA),
          surfaceContainerHigh: const Color(0xFFEBE7E2),
          surfaceContainerHighest: const Color(0xFFE4DFD9),
          outline: const Color(0xFF8A96A3),
          outlineVariant: const Color(0xFFDCD8D2),
        );
        tokens = const BrandTokens(
          heroGradient: [Brand.navy, Color(0xFF1C3A63)],
          onHero: Colors.white,
          brandText: Brand.navy,
          cardBorder: Color(0xFFE6E1DA),
          isHighContrast: false,
        );
      case _Variant.dark:
      case _Variant.black:
        final black = v == _Variant.black;
        final primary = _shade(accent, 0.12);
        final surface = black ? Colors.black : const Color(0xFF0B1628);
        scheme = ColorScheme.fromSeed(
          seedColor: Brand.navy,
          brightness: Brightness.dark,
        ).copyWith(
          primary: primary,
          onPrimary: _onColor(primary),
          secondary: const Color(0xFF9FB3CC),
          onSecondary: Brand.navyDeep,
          tertiary: const Color(0xFF9AA7B4),
          surface: surface,
          onSurface: const Color(0xFFEDEFF3),
          onSurfaceVariant: const Color(0xFFAAB4C0),
          surfaceContainerLowest: black ? Colors.black : const Color(0xFF08111F),
          surfaceContainerLow: black ? const Color(0xFF07090D) : const Color(0xFF0F1C31),
          surfaceContainer: black ? const Color(0xFF0C0F14) : const Color(0xFF13223A),
          surfaceContainerHigh: black ? const Color(0xFF12161D) : const Color(0xFF182943),
          surfaceContainerHighest: black ? const Color(0xFF191E27) : const Color(0xFF1E304C),
          outline: const Color(0xFF5F6D7D),
          outlineVariant: black ? const Color(0xFF1E232B) : const Color(0xFF223554),
        );
        tokens = BrandTokens(
          heroGradient: black
              ? const [Color(0xFF0A1424), Color(0xFF000000)]
              : const [Color(0xFF16305A), Color(0xFF0B1628)],
          onHero: Colors.white,
          brandText: const Color(0xFFF2EDE7),
          cardBorder: black ? const Color(0xFF1C2129) : const Color(0xFF1F3150),
          isHighContrast: false,
        );
      case _Variant.highContrast:
        const y = Brand.hcYellow;
        const k = Brand.hcBlack;
        scheme = const ColorScheme(
          brightness: Brightness.dark,
          primary: y,
          onPrimary: k,
          secondary: y,
          onSecondary: k,
          tertiary: y,
          onTertiary: k,
          error: Color(0xFFFF6B6B),
          onError: k,
          surface: k,
          onSurface: y,
          onSurfaceVariant: y,
          surfaceContainerLowest: k,
          surfaceContainerLow: k,
          surfaceContainer: k,
          surfaceContainerHigh: k,
          surfaceContainerHighest: k,
          outline: y,
          outlineVariant: y,
        );
        tokens = const BrandTokens(
          heroGradient: [k, k],
          onHero: y,
          brandText: y,
          cardBorder: y,
          isHighContrast: true,
        );
    }

    final hc = v == _Variant.highContrast;
    const yellow = Brand.hcYellow;
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: scheme.brightness,
    );

    // google_fonts 9 korzysta z pakietu material_ui (inny typ TextTheme),
    // więc pobieramy tylko nazwy rodzin czcionek.
    final sansFamily = GoogleFonts.inter().fontFamily;
    final serifFamily = GoogleFonts.libreCaslonText().fontFamily;
    final body = base.textTheme.apply(fontFamily: sansFamily);
    TextStyle? serif(TextStyle? t) =>
        t?.copyWith(fontFamily: serifFamily, fontWeight: FontWeight.w700);
    final textTheme = body
        .copyWith(
          displayLarge: serif(body.displayLarge),
          displayMedium: serif(body.displayMedium),
          displaySmall: serif(body.displaySmall),
          headlineLarge: serif(body.headlineLarge),
          headlineMedium: serif(body.headlineMedium),
          headlineSmall: serif(body.headlineSmall),
        )
        .apply(
          bodyColor: scheme.onSurface,
          displayColor: scheme.onSurface,
          // „Podkreślenie” obejmuje KAŻDY tekst w aplikacji (nagłówki,
          // opisy, wartości, etykiety) — nie tylko linki i przyciski.
          decoration: s.underlineLinks ? TextDecoration.underline : null,
        );

    final radius = BorderRadius.circular(18);
    final borderSide = BorderSide(color: tokens.cardBorder, width: hc ? 2 : 1);
    // Elementy klikalne (linki, przyciski, nawigacja, chipy) są podkreślone
    // także w trybie wysokiego kontrastu, nawet gdy podkreślanie tekstu jest wyłączone.
    final underline = s.underlineLinks || hc;
    final deco = underline ? TextDecoration.underline : TextDecoration.none;
    final decoThickness = hc ? 2.5 : 1.6;
    TextStyle ul(TextStyle t) =>
        t.copyWith(decoration: deco, decorationThickness: decoThickness);
    final linkStyle = ul(const TextStyle(fontWeight: FontWeight.w600));

    return base.copyWith(
      textTheme: textTheme,
      scaffoldBackgroundColor: scheme.surface,
      extensions: [tokens],
      visualDensity: VisualDensity.standard,
      focusColor: hc ? AppTheme.y50 : null,
      splashFactory: s.reduceMotion ? NoSplash.splashFactory : null,
      pageTransitionsTheme: s.reduceMotion
          ? const PageTransitionsTheme(builders: {
              TargetPlatform.android: _NoTransition(),
              TargetPlatform.iOS: _NoTransition(),
              TargetPlatform.macOS: _NoTransition(),
              TargetPlatform.windows: _NoTransition(),
              TargetPlatform.linux: _NoTransition(),
            })
          : null,
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLowest,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: radius, side: borderSide),
      ),
      dividerTheme: DividerThemeData(color: tokens.cardBorder, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: hc ? yellow : scheme.primary.withValues(alpha: 0.16),
        selectedIconTheme: IconThemeData(color: hc ? Brand.hcBlack : scheme.primary),
        selectedLabelTextStyle: ul(TextStyle(
          color: hc ? yellow : scheme.primary,
          fontWeight: FontWeight.w700,
        )),
        unselectedLabelTextStyle: ul(TextStyle(color: scheme.onSurfaceVariant)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: hc ? yellow : scheme.primary.withValues(alpha: 0.16),
        labelTextStyle: WidgetStatePropertyAll(
          ul(const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (st) => IconThemeData(
            color: st.contains(WidgetState.selected)
                ? (hc ? Brand.hcBlack : scheme.primary)
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: ul(const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          side: BorderSide(color: hc ? yellow : scheme.outline, width: hc ? 2 : 1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: ul(const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(textStyle: linkStyle),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: hc ? Brand.hcBlack : scheme.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: borderSide,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: borderSide,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      // Kolor etykiety chipu zawsze z motywu — inaczej w ciemnym motywie
      // niewybrane chipy miały czarny tekst na czarnym tle.
      chipTheme: ChipThemeData(
        labelStyle: ul(TextStyle(
          color: WidgetStateColor.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return scheme.onSurface.withValues(alpha: 0.38);
            }
            if (states.contains(WidgetState.selected)) {
              return scheme.onSecondaryContainer;
            }
            return scheme.onSurfaceVariant;
          }),
        )),
      ),
      popupMenuTheme: PopupMenuThemeData(labelTextStyle: WidgetStatePropertyAll(ul(TextStyle(color: scheme.onSurface)))),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 400),
        textStyle: TextStyle(color: hc ? Brand.hcBlack : Colors.white),
        decoration: BoxDecoration(
          color: hc ? yellow : Brand.navyDeep,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      switchTheme: hc
          ? SwitchThemeData(
              trackOutlineColor: const WidgetStatePropertyAll(yellow),
              thumbColor: const WidgetStatePropertyAll(yellow),
              trackColor: WidgetStateProperty.resolveWith(
                (st) => st.contains(WidgetState.selected)
                    ? const Color(0xFF6B6000)
                    : Brand.hcBlack,
              ),
            )
          : null,
    );
  }

  static const y50 = Color(0x80FFE500);
}

class _NoTransition extends PageTransitionsBuilder {
  const _NoTransition();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) =>
      child;
}
