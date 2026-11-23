// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class AppLocalizationsPl extends AppLocalizations {
  AppLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get appTitle => 'Sviniarski Systems';

  @override
  String get motto => 'innovations for all generations';

  @override
  String get navDashboard => 'Pulpit';

  @override
  String get navRooms => 'Pokoje';

  @override
  String get navDevices => 'Urządzenia';

  @override
  String get navAutomations => 'Automatyzacje';

  @override
  String get navIntegrations => 'Integracje';

  @override
  String get navSettings => 'Ustawienia';

  @override
  String get navMenu => 'Menu';

  @override
  String get a11yTitle => 'Dostępność';

  @override
  String get a11yTextSize => 'Rozmiar tekstu';

  @override
  String get a11yTextSmaller => 'Zmniejsz tekst';

  @override
  String get a11yTextLarger => 'Powiększ tekst';

  @override
  String get a11yTextReset => 'Domyślny rozmiar tekstu';

  @override
  String get a11yUnderline => 'Podkreślaj linki i przyciski';

  @override
  String get a11yHighContrast => 'Wysoki kontrast (żółty na czarnym)';

  @override
  String get a11yReduceMotion => 'Ogranicz animacje';

  @override
  String get themeLabel => 'Motyw';

  @override
  String get themeSystem => 'Systemowy';

  @override
  String get themeLight => 'Jasny';

  @override
  String get themeDark => 'Ciemny';

  @override
  String get themeBlack => 'Czarny (OLED)';

  @override
  String get accentLabel => 'Kolor akcentu';

  @override
  String get languageLabel => 'Język';

  @override
  String get loginTitle => 'Witaj w domu';

  @override
  String get loginSubtitle =>
      'Jedno konto. Wszystkie Twoje urządzenia. Na każdym ekranie.';

  @override
  String get email => 'E-mail';

  @override
  String get password => 'Hasło';

  @override
  String get signIn => 'Zaloguj się';

  @override
  String get signUp => 'Załóż konto';

  @override
  String get noAccount => 'Nie masz konta? Załóż je';

  @override
  String get haveAccount => 'Masz już konto? Zaloguj się';

  @override
  String get signOut => 'Wyloguj';

  @override
  String get demoModeBanner =>
      'Tryb demo: backend Supabase nie jest jeszcze skonfigurowany. Możesz zalogować się dowolnym adresem e-mail.';

  @override
  String get authErrorGeneric =>
      'Nie udało się zalogować. Sprawdź dane i spróbuj ponownie.';

  @override
  String get emailInvalid => 'Podaj poprawny adres e-mail';

  @override
  String get passwordTooShort => 'Hasło musi mieć co najmniej 8 znaków';

  @override
  String get checkEmailConfirm =>
      'Sprawdź skrzynkę – wysłaliśmy link potwierdzający.';

  @override
  String dashboardGreeting(String name) {
    return 'Dzień dobry, $name';
  }

  @override
  String get dashboardSubtitle => 'Oto Twój dom w jednym miejscu.';

  @override
  String get statDevices => 'Urządzenia';

  @override
  String get statRooms => 'Pokoje';

  @override
  String get statIntegrations => 'Integracje';

  @override
  String get statAutomations => 'Automatyzacje';

  @override
  String get dashboardEmptyTitle => 'Twój dom czeka na połączenie';

  @override
  String get dashboardEmptyBody =>
      'Połącz swoje konta Supla i eWeLink. Urządzenia obu systemów pojawią się tutaj razem – w pokojach, scenach i automatyzacjach.';

  @override
  String get dashboardIdeaTitle => 'Czego nie zrobi żadna inna aplikacja';

  @override
  String get dashboardIdeaBody =>
      'Czujnik z Supli może włączyć przekaźnik Sonoff. Jedna scena „Wychodzę” wyłączy wszystko – niezależnie od marki.';

  @override
  String get integrationsTitle => 'Integracje';

  @override
  String get integrationsSubtitle =>
      'Połącz konto raz – będzie dostępne na wszystkich Twoich urządzeniach.';

  @override
  String get integrationSuplaDesc =>
      'Polski system automatyki: przekaźniki, rolety, bramy, termometry, liczniki.';

  @override
  String get integrationEwelinkDesc =>
      'Urządzenia Sonoff i zgodne z eWeLink: gniazdka, przełączniki, czujniki.';

  @override
  String get statusNotConnected => 'Niepołączone';

  @override
  String get statusComingSoon => 'Wkrótce';

  @override
  String get connect => 'Połącz';

  @override
  String get connectComingSoon =>
      'Łączenie z tą usługą pojawi się w kolejnej wersji.';

  @override
  String get comingSoonTitle => 'Ta sekcja jest w budowie';

  @override
  String get comingSoonBody => 'Pojawi się, gdy połączysz pierwsze integracje.';

  @override
  String get assistantTitle => 'Asystent';

  @override
  String get assistantOpen => 'Otwórz asystenta';

  @override
  String get assistantClose => 'Zamknij asystenta';

  @override
  String get assistantGreeting =>
      'Cześć! Pomogę Ci znaleźć ustawienie, przejść do ekranu albo połączyć aplikację. Spróbuj: „połącz Supla”, „powiększ tekst”, „wysoki kontrast”.';

  @override
  String get assistantHint => 'Napisz, czego szukasz…';

  @override
  String get assistantSend => 'Wyślij';

  @override
  String get assistantNotUnderstood =>
      'Jeszcze tego nie rozumiem. Pełny asystent AI pojawi się wkrótce – na razie potrafię nawigować i zmieniać ustawienia dostępności.';

  @override
  String assistantNavigating(String target) {
    return 'Przenoszę Cię do: $target';
  }

  @override
  String get assistantDone => 'Gotowe!';

  @override
  String get assistantPreview => 'Wersja podglądowa';

  @override
  String get settingsAccount => 'Konto';

  @override
  String get settingsAppearance => 'Wygląd i dostępność';

  @override
  String get settingsAbout => 'O aplikacji';

  @override
  String settingsVersion(String version) {
    return 'Wersja $version';
  }
}
