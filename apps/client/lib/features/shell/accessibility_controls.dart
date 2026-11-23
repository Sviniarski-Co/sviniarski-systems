import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/settings/app_settings.dart';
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

/// Kompaktowy pasek dostępności do navbaru (szerokie ekrany).
class AccessibilityToolbar extends ConsumerWidget {
  const AccessibilityToolbar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(settingsProvider);
    final c = ref.read(settingsProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      container: true,
      label: l.a11yTitle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _TextSizeButton(
              label: 'A−',
              tooltip: l.a11yTextSmaller,
              fontSize: 13,
              onPressed: s.textScale > AppSettings.minScale
                  ? () => c.changeTextScale(-1)
                  : null,
            ),
            _TextSizeButton(
              label: 'A',
              tooltip: l.a11yTextReset,
              fontSize: 16,
              selected: s.textScale == 1.0,
              onPressed: () => c.setTextScale(1.0),
            ),
            _TextSizeButton(
              label: 'A+',
              tooltip: l.a11yTextLarger,
              fontSize: 19,
              onPressed: s.textScale < AppSettings.maxScale
                  ? () => c.changeTextScale(1)
                  : null,
            ),
            _divider(scheme),
            _ToggleIcon(
              icon: Icons.format_underlined,
              tooltip: l.a11yUnderline,
              value: s.underlineLinks,
              onChanged: c.setUnderlineLinks,
            ),
            _ToggleIcon(
              icon: Icons.contrast,
              tooltip: l.a11yHighContrast,
              value: s.highContrast,
              onChanged: c.setHighContrast,
              activeColors: const (Brand.hcYellow, Brand.hcBlack),
            ),
            _divider(scheme),
            const ThemeMenuButton(),
            const AccentMenuButton(),
            const LanguageMenuButton(),
          ],
        ),
      ),
    );
  }

  Widget _divider(ColorScheme scheme) => Container(
        width: 1,
        height: 24,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        color: scheme.outlineVariant,
      );
}

class _TextSizeButton extends StatelessWidget {
  const _TextSizeButton({
    required this.label,
    required this.tooltip,
    required this.fontSize,
    required this.onPressed,
    this.selected = false,
  });

  final String label;
  final String tooltip;
  final double fontSize;
  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onPressed,
          child: SizedBox(
            width: 40,
            height: 44,
            child: Center(
              child: Text(
                label,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: onPressed == null
                      ? scheme.onSurface.withValues(alpha: 0.35)
                      : (selected ? scheme.primary : scheme.onSurface),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToggleIcon extends StatelessWidget {
  const _ToggleIcon({
    required this.icon,
    required this.tooltip,
    required this.value,
    required this.onChanged,
    this.activeColors,
  });

  final IconData icon;
  final String tooltip;
  final bool value;
  final ValueChanged<bool> onChanged;
  final (Color bg, Color fg)? activeColors;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = activeColors?.$1 ?? scheme.primary;
    final fg = activeColors?.$2 ?? scheme.onPrimary;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        toggled: value,
        label: tooltip,
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: IconButton(
            onPressed: () => onChanged(!value),
            isSelected: value,
            icon: Icon(icon),
            style: IconButton.styleFrom(
              backgroundColor: value ? bg : null,
              foregroundColor: value ? fg : scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class ThemeMenuButton extends ConsumerWidget {
  const ThemeMenuButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(settingsProvider);
    return PopupMenuButton<AppThemeMode>(
      tooltip: l.themeLabel,
      icon: Icon(themeIcon(s.themeMode)),
      initialValue: s.highContrast ? null : s.themeMode,
      onSelected: ref.read(settingsProvider.notifier).setThemeMode,
      itemBuilder: (_) => [
        for (final m in AppThemeMode.values)
          PopupMenuItem(
            value: m,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(themeIcon(m)),
              title: Text(themeLabel(l, m)),
              trailing: !s.highContrast && s.themeMode == m
                  ? const Icon(Icons.check)
                  : null,
            ),
          ),
      ],
    );
  }
}

class AccentMenuButton extends ConsumerWidget {
  const AccentMenuButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(settingsProvider);
    return PopupMenuButton<AccentColor>(
      tooltip: l.accentLabel,
      icon: Icon(Icons.palette_outlined, color: s.highContrast ? null : s.accent.color),
      onSelected: ref.read(settingsProvider.notifier).setAccent,
      itemBuilder: (_) => [
        PopupMenuItem(
          enabled: false,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final a in AccentColor.values)
                AccentSwatch(
                  accent: a,
                  selected: s.accent == a,
                  onTap: () {
                    ref.read(settingsProvider.notifier).setAccent(a);
                    Navigator.of(context).pop();
                  },
                ),
            ],
          ),
        ),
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

class LanguageMenuButton extends ConsumerWidget {
  const LanguageMenuButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final current = Localizations.localeOf(context).languageCode;
    return PopupMenuButton<String>(
      tooltip: l.languageLabel,
      onSelected: (code) =>
          ref.read(settingsProvider.notifier).setLocale(Locale(code)),
      itemBuilder: (_) => [
        for (final e in supportedLanguages.entries)
          PopupMenuItem(
            value: e.key,
            child: Row(
              children: [
                SizedBox(
                  width: 32,
                  child: Text(e.key.toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                Expanded(child: Text(e.value)),
                if (e.key == current) const Icon(Icons.check, size: 18),
              ],
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.translate, size: 20),
            const SizedBox(width: 4),
            Text(current.toUpperCase(),
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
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
