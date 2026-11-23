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
      'Cześć! Pomogę Ci znaleźć ustawienie, przejść do ekranu, połączyć aplikację albo sterować domem. Spróbuj: „połącz Supla”, „włącz światło w salonie”, „otwórz bramę”, „wysoki kontrast”.';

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

  @override
  String get devicesEmptyTitle => 'Brak urządzeń';

  @override
  String get devicesEmptyBody =>
      'Połącz integrację, a urządzenia pojawią się tutaj automatycznie.';

  @override
  String get filterAll => 'Wszystkie';

  @override
  String get deviceOffline => 'Offline';

  @override
  String get deviceOn => 'Włączone';

  @override
  String get deviceOff => 'Wyłączone';

  @override
  String get brightnessLabel => 'Jasność';

  @override
  String positionOpen(int value) {
    return 'Otwarcie $value%';
  }

  @override
  String get actionOpen => 'Otwórz';

  @override
  String get actionClose => 'Zamknij';

  @override
  String get actionStop => 'Stop';

  @override
  String get actionOpenClose => 'Otwórz / zamknij';

  @override
  String get stateClosed => 'Zamknięte';

  @override
  String get stateOpen => 'Otwarte';

  @override
  String humidityLabel(String value) {
    return 'Wilgotność $value%';
  }

  @override
  String get powerLabel => 'Moc chwilowa';

  @override
  String get commandFailed => 'Nie udało się wysłać polecenia';

  @override
  String get statusConnected => 'Połączone';

  @override
  String get statusError => 'Błąd synchronizacji';

  @override
  String get disconnect => 'Rozłącz';

  @override
  String disconnectConfirm(String provider) {
    return 'Rozłączyć $provider? Urządzenia tej marki znikną z aplikacji (w $provider nic się nie zmieni).';
  }

  @override
  String devicesCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count urządzeń',
      many: '$count urządzeń',
      few: '$count urządzenia',
      one: '1 urządzenie',
      zero: 'brak urządzeń',
    );
    return '$_temp0';
  }

  @override
  String connectTitle(String provider) {
    return 'Połącz $provider';
  }

  @override
  String connectOAuth(String provider) {
    return 'Zaloguj przez $provider';
  }

  @override
  String get connectOAuthHint =>
      'Najwygodniej: zaloguj się na swoje konto i zatwierdź dostęp.';

  @override
  String oauthUnavailable(String provider) {
    return 'Logowanie przez $provider będzie dostępne po zarejestrowaniu aplikacji. Na razie użyj tokenu poniżej.';
  }

  @override
  String get orUseToken => 'albo wklej token osobisty';

  @override
  String get tokenLabel => 'Token dostępu';

  @override
  String get suplaTokenHelp =>
      'Supla Cloud → Moje konto → Integracje → Tokeny dostępu. Zaznacz: kanały (odczyt i wykonywanie akcji), urządzenia (odczyt), konto (odczyt).';

  @override
  String get tokenInvalid => 'To nie wygląda na token Supli';

  @override
  String get cancel => 'Anuluj';

  @override
  String connectedSnack(String provider) {
    return 'Połączono $provider';
  }

  @override
  String connectFailed(String reason) {
    return 'Nie udało się połączyć: $reason';
  }

  @override
  String get errTokenRejected => 'Supla odrzuciła token – sprawdź uprawnienia';

  @override
  String get errHubUnreachable => 'brak połączenia z Hubem';

  @override
  String get yourDevices => 'Twoje urządzenia';

  @override
  String get seeAll => 'Zobacz wszystkie';

  @override
  String accountLabel(String label) {
    return 'Konto: $label';
  }

  @override
  String assistantDeviceDone(String device) {
    return '$device: gotowe';
  }
}
