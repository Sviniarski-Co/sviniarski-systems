import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sviniarski_systems/core/settings/app_settings.dart';
import 'package:sviniarski_systems/core/theme/brand.dart';
import 'package:sviniarski_systems/data/account_repository.dart';

void main() {
  test('ustawienia: zapis do konta i odczyt na innym urządzeniu', () {
    const s = AppSettings(
      themeMode: AppThemeMode.black,
      accent: AccentColor.emerald,
      textScale: 1.3,
      underlineLinks: true,
      highContrast: true,
      reduceMotion: true,
      locale: Locale('de'),
    );
    final back = AppSettings.fromJson(s.toJson(), const AppSettings());
    expect(back.themeMode, AppThemeMode.black);
    expect(back.accent, AccentColor.emerald);
    expect(back.textScale, 1.3);
    expect(back.underlineLinks && back.highContrast && back.reduceMotion, isTrue);
    expect(back.locale, const Locale('de'));
  });

  test('nowe konto: tryb jasny i standardowa dostępność', () {
    const s = AppSettings();
    expect(s.themeMode, AppThemeMode.light);
    expect(s.textScale, 1.0);
    expect(s.highContrast || s.underlineLinks || s.reduceMotion, isFalse);
  });

  test('ustawienia: błędne dane z konta nie psują aplikacji', () {
    final back = AppSettings.fromJson(
      {'theme': 'neon', 'textScale': 9.0, 'accent': 42},
      const AppSettings(textScale: 1.15),
    );
    // Nieznany motyw = domyślny (tryb jasny).
    expect(back.themeMode, AppThemeMode.light);
    expect(back.textScale, AppSettings.maxScale);
    expect(back.accent, AccentColor.copper);
    expect(back.locale, isNull);
  });

  test('profil: nick, a bez niego nazwa z e-maila', () {
    expect(const UserProfile(id: '1', email: 'jan.kowalski@x.pl', displayName: 'Janek').label, 'Janek');
    expect(const UserProfile(id: '1', email: 'krzysztof@x.pl').label, 'Krzysztof');
    expect(const UserProfile(id: '1', email: 'a@x.pl', displayName: '   ').label, 'A');
    expect(const UserProfile(id: '1', email: 'ola@x.pl').initial, 'O');
  });
}
