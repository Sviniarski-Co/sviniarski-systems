import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/brand.dart';

enum AppThemeMode { system, light, dark, black }

/// Ustawienia wyglądu i dostępności. Należą do konta: zapisują się w profilu
/// i wracają po zalogowaniu na dowolnym urządzeniu (preferences_sync.dart).
/// Na urządzeniu zostaje kopia, żeby ekran logowania wyglądał jak ostatnio.
/// Nowe konto startuje w trybie jasnym.
@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = AppThemeMode.light,
    this.accent = AccentColor.copper,
    this.textScale = 1.0,
    this.underlineLinks = false,
    this.highContrast = false,
    this.reduceMotion = false,
    this.locale,
  });

  final AppThemeMode themeMode;
  final AccentColor accent;
  final double textScale;
  final bool underlineLinks;
  final bool highContrast;
  final bool reduceMotion;

  /// null = język systemu.
  final Locale? locale;

  static const minScale = 0.85;
  static const maxScale = 1.6;
  static const scaleStep = 0.15;

  /// Zapis do profilu (ustawienia należą do konta, nie do urządzenia).
  Map<String, Object?> toJson() => {
        'theme': themeMode.name,
        'accent': accent.name,
        'textScale': textScale,
        'underline': underlineLinks,
        'highContrast': highContrast,
        'reduceMotion': reduceMotion,
        'locale': locale?.languageCode,
      };

  static AppSettings fromJson(Map<String, Object?> j, AppSettings fallback) => AppSettings(
        themeMode: AppThemeMode.values.asNameMap()[j['theme']] ?? fallback.themeMode,
        accent: AccentColor.values.asNameMap()[j['accent']] ?? fallback.accent,
        textScale: ((j['textScale'] as num?)?.toDouble() ?? fallback.textScale)
            .clamp(minScale, maxScale)
            .toDouble(),
        underlineLinks: j['underline'] as bool? ?? fallback.underlineLinks,
        highContrast: j['highContrast'] as bool? ?? fallback.highContrast,
        reduceMotion: j['reduceMotion'] as bool? ?? fallback.reduceMotion,
        locale: j.containsKey('locale')
            ? (j['locale'] == null ? null : Locale(j['locale'] as String))
            : fallback.locale,
      );

  AppSettings copyWith({
    AppThemeMode? themeMode,
    AccentColor? accent,
    double? textScale,
    bool? underlineLinks,
    bool? highContrast,
    bool? reduceMotion,
    Locale? locale,
    bool clearLocale = false,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      accent: accent ?? this.accent,
      textScale: textScale ?? this.textScale,
      underlineLinks: underlineLinks ?? this.underlineLinks,
      highContrast: highContrast ?? this.highContrast,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      locale: clearLocale ? null : (locale ?? this.locale),
    );
  }
}

/// Nadpisywane w main() po wczytaniu SharedPreferences.
final sharedPrefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPrefsProvider not overridden'),
);

final settingsProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

class SettingsController extends Notifier<AppSettings> {
  static const _kTheme = 'theme';
  static const _kAccent = 'accent';
  static const _kScale = 'textScale';
  static const _kUnderline = 'underline';
  static const _kContrast = 'highContrast';
  static const _kMotion = 'reduceMotion';
  static const _kLocale = 'locale';

  SharedPreferences get _prefs => ref.read(sharedPrefsProvider);

  @override
  AppSettings build() {
    final p = ref.read(sharedPrefsProvider);
    final localeCode = p.getString(_kLocale);
    return AppSettings(
      themeMode: AppThemeMode.values.asNameMap()[p.getString(_kTheme)] ??
          AppThemeMode.light,
      accent: AccentColor.values.asNameMap()[p.getString(_kAccent)] ??
          AccentColor.copper,
      textScale: p.getDouble(_kScale) ?? 1.0,
      underlineLinks: p.getBool(_kUnderline) ?? false,
      highContrast: p.getBool(_kContrast) ?? false,
      reduceMotion: p.getBool(_kMotion) ?? false,
      locale: localeCode == null ? null : Locale(localeCode),
    );
  }

  /// Ustawienia z konta (po zalogowaniu na dowolnym urządzeniu).
  void applyJson(Map<String, Object?> json) {
    final next = AppSettings.fromJson(json, state);
    state = next;
    _prefs.setString(_kTheme, next.themeMode.name);
    _prefs.setString(_kAccent, next.accent.name);
    _prefs.setDouble(_kScale, next.textScale);
    _prefs.setBool(_kUnderline, next.underlineLinks);
    _prefs.setBool(_kContrast, next.highContrast);
    _prefs.setBool(_kMotion, next.reduceMotion);
    if (next.locale == null) {
      _prefs.remove(_kLocale);
    } else {
      _prefs.setString(_kLocale, next.locale!.languageCode);
    }
  }

  void setThemeMode(AppThemeMode mode) {
    state = state.copyWith(themeMode: mode, highContrast: false);
    _prefs.setString(_kTheme, mode.name);
    _prefs.setBool(_kContrast, false);
  }

  void setAccent(AccentColor accent) {
    state = state.copyWith(accent: accent);
    _prefs.setString(_kAccent, accent.name);
  }

  void changeTextScale(int steps) {
    final next = (state.textScale + steps * AppSettings.scaleStep)
        .clamp(AppSettings.minScale, AppSettings.maxScale);
    setTextScale(double.parse(next.toStringAsFixed(2)));
  }

  void setTextScale(double scale) {
    state = state.copyWith(textScale: scale);
    _prefs.setDouble(_kScale, scale);
  }

  void setUnderlineLinks(bool value) {
    state = state.copyWith(underlineLinks: value);
    _prefs.setBool(_kUnderline, value);
  }

  void setHighContrast(bool value) {
    state = state.copyWith(highContrast: value);
    _prefs.setBool(_kContrast, value);
  }

  void setReduceMotion(bool value) {
    state = state.copyWith(reduceMotion: value);
    _prefs.setBool(_kMotion, value);
  }

  void setLocale(Locale? locale) {
    state = locale == null
        ? state.copyWith(clearLocale: true)
        : state.copyWith(locale: locale);
    if (locale == null) {
      _prefs.remove(_kLocale);
    } else {
      _prefs.setString(_kLocale, locale.languageCode);
    }
  }
}
