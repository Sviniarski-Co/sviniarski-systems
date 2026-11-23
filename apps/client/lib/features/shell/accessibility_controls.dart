import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/brand.dart';
import '../../l10n/gen/app_localizations.dart';

const supportedLanguages = <String, String>{
  'pl': 'Polski',
  'en': 'English',
  'de': 'Deutsch',
  'uk': 'Українська',
};

String themeLabel(AppLocalizations l, AppThemeMode m) => switch (m) {
      AppThemeMode.system => l.themeSystem,
      AppThemeMode.light => l.themeLight,
      AppThemeMode.dark => l.themeDark,
      AppThemeMode.black => l.themeBlack,
    };

IconData themeIcon(AppThemeMode m) => switch (m) {
      AppThemeMode.system => Icons.brightness_auto_outlined,
      AppThemeMode.light => Icons.light_mode_outlined,
      AppThemeMode.dark => Icons.dark_mode_outlined,
      AppThemeMode.black => Icons.contrast,
    };

/// Przycisk z ikoną ludzika: wszystkie ustawienia dostępności, wyglądu
/// i języka w jednym miejscu — na każdej szerokości ekranu.
/// Szerokie ekrany: panel rozwijany pod przyciskiem; telefon: arkusz od dołu.
class AccessibilityMenuButton extends ConsumerWidget {
  const AccessibilityMenuButton({super.key});

  static const _sheetBreakpoint = 600.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(settingsProvider);
    final scheme = Theme.of(context).colorScheme;
    // Kropka przypomina, że jakieś ułatwienie jest włączone.
    final active = s.textScale != 1.0 ||
        s.underlineLinks ||
        s.highContrast ||
        s.reduceMotion;

    return Semantics(
      button: true,
      label: l.a11yTitle,
      excludeSemantics: true,
      child: Badge(
        isLabelVisible: active,
        smallSize: 9,
        backgroundColor: scheme.primary,
        child: IconButton(
          tooltip: l.a11yTitle,
          icon: const Icon(Icons.accessibility_new),
          onPressed: () => open(context),
        ),
      ),
    );
  }

  static void open(BuildContext context) {
    final l = AppLocalizations.of(context);
    final size = MediaQuery.sizeOf(context);
    if (size.width < _sheetBreakpoint) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: size.height * 0.85),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: _PanelBody(title: l.a11yTitle),
            ),
          ),
        ),
      );
      return;
    }

    // Panel zakotwiczony pod przyciskiem (prawy górny róg).
    final box = context.findRenderObject() as RenderBox?;
    final origin = box?.localToGlobal(Offset.zero) ?? Offset.zero;
    final top = origin.dy + (box?.size.height ?? 48) + 6;
    final right = size.width - origin.dx - (box?.size.width ?? 48);

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).closeButtonLabel,
      barrierColor: Colors.black.withValues(alpha: 0.12),
      transitionDuration: MediaQuery.of(context).disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 160),
      pageBuilder: (context, _, _) {
        final scheme = Theme.of(context).colorScheme;
        final hc = Theme.of(context).extension<BrandTokens>()?.isHighContrast ?? false;
        return Stack(
          children: [
            Positioned(
              top: top,
              right: math.max(12, right),
              child: Material(
                elevation: 8,
                color: scheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                      color: hc ? scheme.primary : scheme.outlineVariant,
                      width: hc ? 2 : 1),
                ),
                clipBehavior: Clip.antiAlias,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 380,
                    maxHeight: size.height - top - 16,
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: _PanelBody(title: l.a11yTitle, closeButton: true),
                  ),
                ),
              ),
            ),
          ],
        );
      },
      transitionBuilder: (context, anim, _, child) => FadeTransition(
        opacity: anim,
        child: child,
      ),
    );
  }
}

class _PanelBody extends StatelessWidget {
  const _PanelBody({required this.title, this.closeButton = false});
  final String title;
  final bool closeButton;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Icon(Icons.accessibility_new),
            const SizedBox(width: 10),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title, style: Theme.of(context).textTheme.titleLarge),
              ),
            ),
            if (closeButton)
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonLabel,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
          ],
        ),
        const SizedBox(height: 12),
        const AccessibilityPanel(),
      ],
    );
  }
}

class AccentSwatch extends StatelessWidget {
  const AccentSwatch({
    super.key,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final AccentColor accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: accent.name,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: accent.color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? scheme.onSurface : Colors.transparent,
              width: 3,
            ),
          ),
          child: selected
              ? const Icon(Icons.check, color: Colors.white, size: 18)
              : null,
        ),
      ),
    );
  }
}

/// Pełny panel dostępności: arkusz na telefonie i sekcja w Ustawieniach.
class AccessibilityPanel extends ConsumerWidget {
  const AccessibilityPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(settingsProvider);
    final c = ref.read(settingsProvider.notifier);
    final text = Theme.of(context).textTheme;
    final current = Localizations.localeOf(context).languageCode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.a11yTextSize, style: text.titleSmall),
        const SizedBox(height: 8),
        Row(
          children: [
            IconButton.outlined(
              tooltip: l.a11yTextSmaller,
              onPressed: s.textScale > AppSettings.minScale
                  ? () => c.changeTextScale(-1)
                  : null,
              icon: const Icon(Icons.text_decrease),
            ),
            Expanded(
              child: Slider(
                value: s.textScale,
                min: AppSettings.minScale,
                max: AppSettings.maxScale,
                divisions: ((AppSettings.maxScale - AppSettings.minScale) /
                        AppSettings.scaleStep)
                    .round(),
                label: '${(s.textScale * 100).round()}%',
                onChanged: c.setTextScale,
              ),
            ),
            IconButton.outlined(
              tooltip: l.a11yTextLarger,
              onPressed: s.textScale < AppSettings.maxScale
                  ? () => c.changeTextScale(1)
                  : null,
              icon: const Icon(Icons.text_increase),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.format_underlined),
          title: Text(l.a11yUnderline),
          value: s.underlineLinks,
          onChanged: c.setUnderlineLinks,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.contrast),
          title: Text(l.a11yHighContrast),
          value: s.highContrast,
          onChanged: c.setHighContrast,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.motion_photos_off_outlined),
          title: Text(l.a11yReduceMotion),
          value: s.reduceMotion,
          onChanged: c.setReduceMotion,
        ),
        const SizedBox(height: 16),
        Text(l.themeLabel, style: text.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final m in AppThemeMode.values)
              ChoiceChip(
                avatar: Icon(themeIcon(m), size: 18),
                label: Text(themeLabel(l, m)),
                selected: !s.highContrast && s.themeMode == m,
                onSelected: (_) => c.setThemeMode(m),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(l.accentLabel, style: text.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final a in AccentColor.values)
              AccentSwatch(
                accent: a,
                selected: s.accent == a,
                onTap: () => c.setAccent(a),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(l.languageLabel, style: text.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in supportedLanguages.entries)
              ChoiceChip(
                label: Text(e.value),
                selected: current == e.key,
                onSelected: (_) => c.setLocale(Locale(e.key)),
              ),
          ],
        ),
      ],
    );
  }
}
