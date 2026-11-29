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
  String get motto => 'SYSTEMS';

  @override
  String get navDashboard => 'Pulpit';

  @override
  String get navRooms => 'Pokoje';

  @override
  String get navDevices => 'Urządzenia';

  @override
  String get navAutomations => 'Sceny';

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
  String get a11yUnderline => 'Podkreślaj cały tekst';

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
      'Cześć! Pomogę Ci sterować domem i znaleźć to, czego szukasz. Spróbuj: „uruchom scenę Dobranoc”, „włącz światło w salonie”, „pokaż kuchnię”, „połącz Supla”, „wysoki kontrast”.';

  @override
  String get assistantHint => 'Napisz, czego szukasz…';

  @override
  String get assistantSend => 'Wyślij';

  @override
  String get assistantNotUnderstood =>
      'Jeszcze tego nie rozumiem. Spróbuj prościej, np. „włącz światło w kuchni” albo „uruchom scenę Dobranoc”.';

  @override
  String assistantNavigating(String target) {
    return 'Przenoszę Cię do: $target';
  }

  @override
  String get assistantDone => 'Gotowe!';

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
  String updateAvailable(String version) {
    return 'Dostępna jest nowa wersja $version';
  }

  @override
  String get updateDownload => 'Pobierz';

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
  String oauthSoon(String provider) {
    return 'Logowanie przez $provider będzie dostępne wkrótce.';
  }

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

  @override
  String get integrationDemoDesc =>
      'Przykładowe urządzenia – wypróbuj aplikację, zanim podłączysz własne.';

  @override
  String get roleOwner => 'Właściciel';

  @override
  String get roleAdmin => 'Administrator';

  @override
  String get roleMember => 'Domownik';

  @override
  String get roleGuest => 'Gość (tylko podgląd)';

  @override
  String get roleChild => 'Dziecko';

  @override
  String get cmdOn => 'Włącz';

  @override
  String get cmdOff => 'Wyłącz';

  @override
  String get cmdToggle => 'Przełącz';

  @override
  String cmdBrightness(int value) {
    return 'Jasność $value%';
  }

  @override
  String get cmdOpen => 'Otwórz w pełni';

  @override
  String get cmdClose => 'Zamknij w pełni';

  @override
  String get delete => 'Usuń';

  @override
  String get save => 'Zapisz';

  @override
  String get rename => 'Zmień nazwę';

  @override
  String get nameRequired => 'Podaj nazwę';

  @override
  String get genericError => 'Coś poszło nie tak. Spróbuj ponownie.';

  @override
  String get iconLabel => 'Ikona';

  @override
  String get addRoom => 'Dodaj pokój';

  @override
  String get roomName => 'Nazwa pokoju';

  @override
  String get noRoom => 'Bez pokoju';

  @override
  String get roomsEmptyTitle => 'Nie masz jeszcze pokoi';

  @override
  String get roomsEmptyBody =>
      'Dodaj pokoje i przypisz do nich urządzenia – łatwiej będzie je znaleźć, a asystent zrozumie „pokaż kuchnię”.';

  @override
  String roomActive(int count) {
    return 'aktywne: $count';
  }

  @override
  String get roomNotFound => 'Nie znaleziono pokoju.';

  @override
  String get roomEmpty => 'W tym pokoju nie ma jeszcze urządzeń.';

  @override
  String get assignDevices => 'Przypisz urządzenia';

  @override
  String deleteRoomConfirm(String name) {
    return 'Usunąć pokój $name? Urządzenia zostaną, tylko bez przypisanego pokoju.';
  }

  @override
  String get deviceOptions => 'Opcje urządzenia';

  @override
  String get renameDevice => 'Zmień nazwę';

  @override
  String get deviceName => 'Nazwa urządzenia';

  @override
  String get favoriteAdd => 'Dodaj do ulubionych';

  @override
  String get favoriteRemove => 'Usuń z ulubionych';

  @override
  String get favoritesTitle => 'Ulubione';

  @override
  String get moveToRoom => 'Przenieś do pokoju';

  @override
  String get scenesTitle => 'Sceny';

  @override
  String get scenesSubtitle =>
      'Jedno dotknięcie – wiele urządzeń naraz, niezależnie od marki.';

  @override
  String get scenesEmptyTitle => 'Nie masz jeszcze scen';

  @override
  String get scenesEmptyBody =>
      'Utwórz scenę, np. „Dobranoc” – zgasi światła i zamknie rolety jednym dotknięciem.';

  @override
  String get newScene => 'Nowa scena';

  @override
  String get editScene => 'Edytuj scenę';

  @override
  String get sceneName => 'Nazwa sceny';

  @override
  String get sceneActions => 'Co ma się stać';

  @override
  String get sceneFromCurrent => 'Wypełnij obecnym stanem';

  @override
  String get sceneFromCurrentHint =>
      'Ustaw dom tak, jak lubisz, i zapisz to jako scenę jednym kliknięciem.';

  @override
  String get sceneNoActions => 'Wybierz przynajmniej jedno urządzenie.';

  @override
  String sceneActionsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count akcji',
      many: '$count akcji',
      few: '$count akcje',
      one: '1 akcja',
      zero: 'brak akcji',
    );
    return '$_temp0';
  }

  @override
  String sceneRan(String name) {
    return 'Scena „$name” uruchomiona';
  }

  @override
  String sceneRanPartial(String name, int failed, int total) {
    return 'Scena „$name”: $failed z $total poleceń się nie powiodło';
  }

  @override
  String deleteSceneConfirm(String name) {
    return 'Usunąć scenę $name?';
  }

  @override
  String get automationsComingTitle => 'Automatyzacje – wkrótce';

  @override
  String get automationsComingBody =>
      'Reguły „jeśli → to” między markami, np. czujnik Supli włącza gniazdko Sonoff.';

  @override
  String get settingsHome => 'Dom i domownicy';

  @override
  String get homeName => 'Nazwa domu';

  @override
  String get homesLabel => 'Twoje domy';

  @override
  String get membersTitle => 'Domownicy';

  @override
  String get you => '(Ty)';

  @override
  String get removeMember => 'Usuń z domu';

  @override
  String removeMemberConfirm(String name) {
    return 'Usunąć $name z domu?';
  }

  @override
  String get inviteMember => 'Zaproś domownika';

  @override
  String get inviteRole => 'Jaką rolę ma mieć?';

  @override
  String get inviteCodeTitle => 'Kod zaproszenia';

  @override
  String get inviteCodeBody =>
      'Przekaż ten kod domownikowi. Wpisze go w Ustawieniach → Dołącz do domu. Kod jest jednorazowy i ważny 7 dni.';

  @override
  String get copy => 'Kopiuj';

  @override
  String get copied => 'Skopiowano';

  @override
  String get joinHome => 'Dołącz do domu';

  @override
  String get inviteCodeLabel => 'Kod zaproszenia';

  @override
  String get joinedHome => 'Dołączono do domu';

  @override
  String get inviteInvalid =>
      'Kod jest nieprawidłowy, wykorzystany albo wygasł.';

  @override
  String get leaveHome => 'Opuść dom';

  @override
  String leaveHomeConfirm(String name) {
    return 'Opuścić dom $name? Stracisz dostęp do jego urządzeń.';
  }

  @override
  String assistantSceneDone(String name) {
    return 'Uruchamiam scenę „$name”';
  }

  @override
  String get assistantSubtitle => 'AI · bez Twoich danych osobowych';

  @override
  String get assistantThinking => 'Myślę…';

  @override
  String get assistantRateLimited =>
      'Dużo pytań naraz – spróbuj za kilka minut.';

  @override
  String get assistantAiUnavailable =>
      'Asystent AI jest chwilowo niedostępny. Proste polecenia nadal działają.';

  @override
  String get assistantNoPermission =>
      'Nie masz uprawnień do sterowania w tym domu.';

  @override
  String assistantActionsFailed(int count) {
    return 'Nie udało się wykonać poleceń: $count';
  }

  @override
  String get gateClosed => 'Zamknięta';

  @override
  String get gateOpen => 'Otwarta';

  @override
  String get gatePartial => 'Częściowo otwarta';

  @override
  String get gateUnknown => 'Stan nieznany (brak czujnika)';

  @override
  String get actionStep => 'Krok';

  @override
  String get actionStepHint =>
      'Każde naciśnięcie: otwórz → stop → zamknij → stop';

  @override
  String get commandSent => 'Wysłano polecenie';

  @override
  String get calibrating => 'Kalibracja…';

  @override
  String get detectedYes => 'Wykryto';

  @override
  String get detectedNo => 'Brak';

  @override
  String get colorLabel => 'Kolor';

  @override
  String get chooseColor => 'Wybierz kolor';

  @override
  String get energyTotal => 'Energia pobrana';

  @override
  String get energyReturned => 'Energia oddana';

  @override
  String get energyReactive => 'Energia bierna';

  @override
  String get costLabel => 'Koszt';

  @override
  String get pricePerUnit => 'Cena za jednostkę';

  @override
  String get readingsTitle => 'Odczyty';

  @override
  String get phasesTitle => 'Fazy';

  @override
  String phaseLabel(int n) {
    return 'Faza $n';
  }

  @override
  String get voltageLabel => 'Napięcie';

  @override
  String get currentLabel => 'Prąd';

  @override
  String get reactivePower => 'Moc bierna';

  @override
  String get apparentPower => 'Moc pozorna';

  @override
  String get powerFactor => 'Współczynnik mocy (cos φ)';

  @override
  String get phaseAngle => 'Kąt fazowy';

  @override
  String get frequencyLabel => 'Częstotliwość';

  @override
  String get meterReading => 'Stan licznika';

  @override
  String get impulses => 'Impulsy';

  @override
  String get impulsesPerUnit => 'Impulsów na jednostkę';

  @override
  String get rawState => 'Stan urządzenia';

  @override
  String rawStateCount(int count) {
    return 'Szczegóły: $count wartości';
  }

  @override
  String get details => 'Szczegóły';

  @override
  String get deviceOnline => 'Online';

  @override
  String get historyTitle => 'Historia';

  @override
  String get range24h => '24 h';

  @override
  String get range7d => '7 dni';

  @override
  String get range30d => '30 dni';

  @override
  String get noHistory =>
      'Brak danych historii. Odczyty zapisują się co 5 minut – wykres pojawi się wkrótce.';

  @override
  String get dailyUsage => 'Zużycie dzienne';

  @override
  String get usedInRange => 'Zużycie w okresie';

  @override
  String get averageLabel => 'Średnio';

  @override
  String get minLabel => 'Minimum';

  @override
  String get maxLabel => 'Maksimum';

  @override
  String get forecastTitle => 'Prognoza zużycia';

  @override
  String get todayLabel => 'Dziś';

  @override
  String get monthLabel => 'Ten miesiąc';

  @override
  String get forecastLabel => 'prognoza';

  @override
  String get soFarLabel => 'Dotychczas';

  @override
  String get confidenceLow =>
      'Prognoza orientacyjna – mniej niż tydzień historii.';

  @override
  String get confidenceMedium =>
      'Prognoza poprawi się po 3 tygodniach historii.';

  @override
  String get partialHistoryNote =>
      'Historia obejmuje tylko część miesiąca, więc „dotychczas” może być zaniżone.';

  @override
  String get anomaliesTitle => 'Nietypowe zużycie';

  @override
  String get noAnomalies => 'Brak nietypowego zużycia w tym okresie.';

  @override
  String anomalyDetail(String peak, String expected) {
    return 'Szczyt $peak, zwykle o tej porze $expected';
  }

  @override
  String get phasesChart => 'Fazy w czasie';

  @override
  String get dailyCounter => 'Zużycie dzienne';

  @override
  String get dailyTemperature => 'Temperatura dzienna (min–max)';

  @override
  String get humidityChart => 'Wilgotność';

  @override
  String get profileTitle => 'Typowy dzień (średnia moc w każdej godzinie)';

  @override
  String get weekdays => 'Dni robocze';

  @override
  String get weekend => 'Weekend';

  @override
  String get analyticsUnavailable => 'Analityka jest chwilowo niedostępna.';

  @override
  String get openSettings => 'Ustawienia konta';

  @override
  String get changePhoto => 'Zmień zdjęcie';

  @override
  String get removePhoto => 'Usuń zdjęcie';

  @override
  String get photoHint => 'PNG, JPG lub WebP, maks. 2 MB. Widzą je domownicy.';

  @override
  String get photoTooLarge => 'Zdjęcie jest za duże (maks. 2 MB).';

  @override
  String get photoUpdated => 'Zapisano zdjęcie';

  @override
  String get nickname => 'Nick';

  @override
  String get nicknameHint => 'Tak będą Cię widzieć domownicy';

  @override
  String get nicknameInvalid => 'Nick musi mieć od 2 do 40 znaków';

  @override
  String get saved => 'Zapisano';

  @override
  String get changeEmail => 'Zmień e-mail';

  @override
  String get newEmail => 'Nowy adres e-mail';

  @override
  String emailChangeSent(String email) {
    return 'Wysłaliśmy link potwierdzający na $email. Adres zmieni się po kliknięciu w link (Supabase może też poprosić o potwierdzenie na obecnym adresie).';
  }

  @override
  String get changePassword => 'Zmień hasło';

  @override
  String get currentPassword => 'Obecne hasło';

  @override
  String get newPassword => 'Nowe hasło';

  @override
  String get repeatPassword => 'Powtórz nowe hasło';

  @override
  String get passwordsDontMatch => 'Hasła się nie zgadzają';

  @override
  String get wrongPassword => 'Obecne hasło jest nieprawidłowe';

  @override
  String get passwordChanged => 'Hasło zostało zmienione';

  @override
  String get syncedSettingsNote =>
      'Wygląd, dostępność, język i wybrany dom zapisują się na Twoim koncie – na każdym urządzeniu są takie same.';

  @override
  String get continueWithGoogle => 'Kontynuuj z Google';

  @override
  String get orDivider => 'lub';

  @override
  String get googleUnavailableDemo =>
      'Logowanie przez Google, Facebooka i Microsoft działa po podłączeniu serwera kont (Supabase).';

  @override
  String get twoFactorTitle => 'Logowanie dwuetapowe';

  @override
  String get twoFactorPrompt =>
      'Wpisz 6-cyfrowy kod z aplikacji uwierzytelniającej (np. Google Authenticator).';

  @override
  String get twoFactorCode => 'Kod z aplikacji';

  @override
  String get twoFactorVerify => 'Potwierdź';

  @override
  String get twoFactorInvalid =>
      'Kod jest nieprawidłowy albo wygasł. Spróbuj z nowym kodem.';

  @override
  String get twoFactorCodeFormat => 'Kod ma 6 cyfr';

  @override
  String get twoFactorUseOtherAccount => 'Zaloguj się na inne konto';

  @override
  String get securityTitle => 'Bezpieczeństwo';

  @override
  String get twoFactorOn =>
      'Włączone – przy logowaniu poprosimy o kod z aplikacji.';

  @override
  String get twoFactorOff =>
      'Wyłączone – do logowania wystarczy hasło lub konto Google.';

  @override
  String get twoFactorEnable => 'Włącz';

  @override
  String get twoFactorDisable => 'Wyłącz';

  @override
  String get twoFactorStep1 =>
      'Zainstaluj aplikację uwierzytelniającą, np. Google Authenticator lub Microsoft Authenticator.';

  @override
  String get twoFactorStep2 =>
      'Zeskanuj kod QR w aplikacji albo wpisz klucz ręcznie.';

  @override
  String get twoFactorStep3 => 'Wpisz 6-cyfrowy kod, który pokaże aplikacja.';

  @override
  String get twoFactorSecret => 'Klucz';

  @override
  String get twoFactorCopy => 'Kopiuj klucz';

  @override
  String get twoFactorCopied => 'Skopiowano klucz';

  @override
  String get twoFactorOpenApp => 'Otwórz w aplikacji';

  @override
  String get twoFactorEnabledMsg => 'Logowanie dwuetapowe jest włączone';

  @override
  String get twoFactorDisabledMsg => 'Logowanie dwuetapowe zostało wyłączone';

  @override
  String get twoFactorDisableConfirm =>
      'Wyłączyć logowanie dwuetapowe? Do zalogowania wystarczy wtedy samo hasło.';

  @override
  String get twoFactorDemo =>
      'Dostępne po podłączeniu serwera kont (Supabase).';

  @override
  String get twoFactorDisableNeedsCode =>
      'Aby potwierdzić, że to Ty, wpisz aktualny kod z aplikacji uwierzytelniającej.';

  @override
  String get setPassword => 'Ustaw hasło';

  @override
  String get noPasswordYet =>
      'Brak – logujesz się przez Google, Facebooka lub Microsoft';

  @override
  String get setPasswordIntro =>
      'Ustaw hasło, aby logować się także e-mailem. Dla bezpieczeństwa wyślemy kod na adres e-mail Twojego konta.';

  @override
  String get sendEmailCode => 'Wyślij kod';

  @override
  String get emailCodeSent =>
      'Wysłaliśmy kod na adres e-mail Twojego konta. Wpisz go poniżej razem z nowym hasłem.';

  @override
  String get emailCode => 'Kod z e-maila';

  @override
  String get wrongEmailCode => 'Kod z e-maila jest nieprawidłowy albo wygasł';

  @override
  String get navHistory => 'Historia';

  @override
  String get historySubtitle => 'Kto, co i kiedy – ostatnie 7 dni.';

  @override
  String get historyFilterActions => 'Akcje';

  @override
  String get historyFilterStates => 'Stany';

  @override
  String get historyFilterChanges => 'Zmiany';

  @override
  String get historyEmpty => 'Brak wpisów z ostatnich 7 dni.';

  @override
  String get historyToday => 'Dziś';

  @override
  String get historyYesterday => 'Wczoraj';

  @override
  String get historySystem => 'Urządzenie';

  @override
  String get historySomeone => 'Ktoś';

  @override
  String get historyAssistant => 'przez asystenta';

  @override
  String get historyOnline => 'Połączenie wróciło';

  @override
  String get historyOffline => 'Utracono połączenie';

  @override
  String get historyNoRoom => 'bez pokoju';

  @override
  String historySceneRun(String name) {
    return 'Uruchomiono scenę „$name”';
  }

  @override
  String historyRoomCreated(String name) {
    return 'Dodano pokój „$name”';
  }

  @override
  String historyRoomRenamed(String from, String to) {
    return 'Zmieniono nazwę pokoju „$from” na „$to”';
  }

  @override
  String historyRoomDeleted(String name) {
    return 'Usunięto pokój „$name”';
  }

  @override
  String historySceneCreated(String name) {
    return 'Dodano scenę „$name”';
  }

  @override
  String historySceneUpdated(String name) {
    return 'Zmieniono scenę „$name”';
  }

  @override
  String historySceneDeleted(String name) {
    return 'Usunięto scenę „$name”';
  }

  @override
  String historyDeviceRenamed(String from, String to) {
    return 'Zmieniono nazwę „$from” na „$to”';
  }

  @override
  String historyDeviceMoved(String device, String room) {
    return '$device → $room';
  }

  @override
  String historyMemberJoined(String name) {
    return '$name dołącza do domu';
  }

  @override
  String historyMemberRemoved(String name) {
    return 'Usunięto z domu: $name';
  }

  @override
  String historyMemberRole(String name, String role) {
    return '$name: nowa rola – $role';
  }

  @override
  String historyInviteCreated(String role) {
    return 'Utworzono zaproszenie ($role)';
  }

  @override
  String historyHomeRenamed(String to) {
    return 'Zmieniono nazwę domu na „$to”';
  }

  @override
  String historyIntegrationConnected(String provider) {
    return 'Połączono $provider';
  }

  @override
  String historyIntegrationDisconnected(String provider) {
    return 'Odłączono $provider';
  }

  @override
  String get historyShowMore => 'Pokaż starsze';

  @override
  String get emailNotConfirmed =>
      'To konto nie jest jeszcze potwierdzone. Kliknij link z e-maila albo wyślij go ponownie.';

  @override
  String get resendConfirmation => 'Wyślij e-mail ponownie';

  @override
  String get confirmationResent =>
      'Wysłaliśmy nowy link. Sprawdź też folder Spam.';

  @override
  String get emailRateLimited =>
      'Wysłano już kilka maili – spróbuj ponownie za kilka minut.';

  @override
  String get noticeNow => 'teraz';

  @override
  String get noticeMemberJoined => 'dołączył(a) do domu';

  @override
  String noticeYouJoined(String home) {
    return 'Dołączyłeś(-aś) do domu „$home”';
  }

  @override
  String get historyTabUsers => 'Użytkownicy';

  @override
  String historyMemberLeft(String name) {
    return '$name opuszcza dom';
  }

  @override
  String get noticeMemberLeft => 'opuścił(a) dom';

  @override
  String noticeMemberRemoved(String name) {
    return 'usunął(-ęła) z domu: $name';
  }

  @override
  String noticeRoleChanged(String name, String role) {
    return 'zmienił(a) rolę: $name – $role';
  }

  @override
  String noticeYourRole(String role) {
    return 'zmienił(a) Twoją rolę na: $role';
  }

  @override
  String noticeYouLeft(String home) {
    return 'Opuściłeś(-aś) dom „$home”';
  }

  @override
  String noticeYouWereRemoved(String home) {
    return 'Usunięto Cię z domu „$home”';
  }

  @override
  String noticeYouRemoved(String name) {
    return 'usunąłeś(-aś) z domu: $name';
  }

  @override
  String noticeYouChangedRole(String name, String role) {
    return 'zmieniłeś(-aś) rolę: $name – $role';
  }

  @override
  String noticeHomeRenamed(String home) {
    return 'zmienił(a) nazwę domu na „$home”';
  }

  @override
  String noticeYouRenamedHome(String home) {
    return 'zmieniłeś(-aś) nazwę domu na „$home”';
  }

  @override
  String get termsTitle => 'Regulamin';

  @override
  String get termsAcceptPrefix => 'Korzystając z aplikacji, akceptujesz';

  @override
  String get termsOnlyInEnglish => '';

  @override
  String get trademarkNotice =>
      'Sviniarski Systems łączy się z SUPLA i eWeLink wyłącznie przez ich oficjalne API, po Twojej autoryzacji. SUPLA, eWeLink i inne znaki należą do ich właścicieli; aplikacja nie jest z nimi powiązana.';

  @override
  String get openSourceLicenses => 'Licencje open source';

  @override
  String get privacyTitle => 'Polityka prywatności';

  @override
  String get continueWithFacebook => 'Kontynuuj z Facebookiem';

  @override
  String get continueWithMicrosoft => 'Kontynuuj z Microsoft';

  @override
  String get socialNoEmail =>
      'Ta platforma nie udostępniła adresu e-mail, a konto w aplikacji jest przypisane do e-maila. Zaloguj się inną metodą albo dodaj e-mail w ustawieniach tej platformy.';

  @override
  String get checkingAccount => 'Sprawdzanie konta…';

  @override
  String linkTitle(String provider) {
    return 'Połącz logowanie przez $provider';
  }

  @override
  String linkPrompt(String email, String provider) {
    return 'Konto $email już istnieje. Aby od teraz logować się do niego przez $provider, podaj raz hasło do tego konta.';
  }

  @override
  String get linkConfirm => 'Połącz i zaloguj';

  @override
  String get linkWrongPassword => 'Nieprawidłowe hasło.';

  @override
  String get linkTooManyAttempts =>
      'Zbyt wiele prób. Spróbuj ponownie za 15 minut.';

  @override
  String get createPasswordTitle => 'Ustaw hasło do konta';

  @override
  String createPasswordPrompt(String email) {
    return 'Konto $email jest gotowe. Ustaw hasło — zalogujesz się nim także e-mailem, a przy łączeniu kolejnych platform potwierdzisz, że to Ty.';
  }

  @override
  String get createPasswordSave => 'Zapisz hasło i przejdź dalej';

  @override
  String get signInMethods => 'Sposoby logowania';

  @override
  String get navAdvanced => 'Zaawansowane';

  @override
  String get navRules => 'Automatyzacje';

  @override
  String get more => 'Więcej';

  @override
  String get edit => 'Edytuj';

  @override
  String get deviceRemoved => 'usunięte urządzenie';

  @override
  String get forgotPassword => 'Nie pamiętasz hasła?';

  @override
  String get resetPasswordDialogBody =>
      'Podaj adres e-mail konta — wyślemy link do ustawienia nowego hasła.';

  @override
  String get resetPasswordSend => 'Wyślij link';

  @override
  String get resetLinkSent =>
      'Jeśli konto z tym adresem istnieje, wysłaliśmy na niego link do ustawienia nowego hasła.';

  @override
  String get resetPasswordTitle => 'Ustaw nowe hasło';

  @override
  String resetPasswordPrompt(String email) {
    return 'Wpisz nowe hasło do konta $email.';
  }

  @override
  String get resetPasswordSave => 'Zapisz nowe hasło';

  @override
  String get resetSamePassword => 'Nowe hasło musi być inne niż poprzednie.';

  @override
  String get trigTurnsOn => 'włączy się';

  @override
  String get trigTurnsOff => 'wyłączy się';

  @override
  String get trigOpens => 'otworzy się';

  @override
  String get trigCloses => 'zamknie się';

  @override
  String get trigDetects => 'wykryje (np. ruch)';

  @override
  String get trigClears => 'przestanie wykrywać';

  @override
  String get trigAbove => 'przekroczy';

  @override
  String get trigBelow => 'spadnie poniżej';

  @override
  String get everyDay => 'Codziennie';

  @override
  String whenDevice(String device, String what) {
    return 'Gdy $device $what';
  }

  @override
  String get automationsSubtitle =>
      'Reguły „jeśli → to” dla wszystkich urządzeń: o określonej porze albo gdy coś się zmieni w domu.';

  @override
  String get newAutomation => 'Nowa automatyzacja';

  @override
  String get editAutomation => 'Edytuj automatyzację';

  @override
  String get automationsEmptyTitle => 'Brak automatyzacji';

  @override
  String get automationsEmptyBody =>
      'Na przykład: o 22:00 zamknij rolety albo gdy brama się otworzy, zapal światło na podjeździe.';

  @override
  String onlyBetween(String from, String to) {
    return 'Tylko $from–$to';
  }

  @override
  String lastRun(String time) {
    return 'Ostatnio: $time';
  }

  @override
  String get automationsCloudNote =>
      'Automatyzacje działają w chmurze — także gdy aplikacja jest zamknięta. Każde uruchomienie widać w Historii.';

  @override
  String get deleteAutomationTitle => 'Usunąć automatyzację?';

  @override
  String deleteAutomationBody(String name) {
    return 'Automatyzacja „$name” przestanie działać.';
  }

  @override
  String get automationNeedsValue => 'Podaj wartość progu.';

  @override
  String get automationNeedsTrigger =>
      'Wybierz, kiedy automatyzacja ma się uruchomić.';

  @override
  String get automationNeedsAction => 'Wybierz przynajmniej jedną akcję.';

  @override
  String get automationName => 'Nazwa automatyzacji';

  @override
  String get automationEnabled => 'Włączona';

  @override
  String get automationWhen => 'Kiedy';

  @override
  String get triggerSchedule => 'O godzinie';

  @override
  String get triggerDevice => 'Gdy urządzenie';

  @override
  String get atTime => 'Godzina';

  @override
  String get everyDayHint => 'Bez zaznaczonych dni = codziennie.';

  @override
  String get noWatchableDevices =>
      'Brak urządzeń, których stan można obserwować.';

  @override
  String get thresholdValue => 'Wartość';

  @override
  String get automationCondition => 'Warunek';

  @override
  String get automationConditionHint =>
      'Opcjonalnie — np. światło z czujnika ruchu tylko wieczorem.';

  @override
  String get onlyBetweenToggle => 'Tylko w określonych godzinach';

  @override
  String get fromTime => 'Od';

  @override
  String get toTime => 'Do';

  @override
  String get automationDo => 'Co zrobić';

  @override
  String get runScenes => 'Uruchom sceny';

  @override
  String get controlDevices => 'Steruj urządzeniami';

  @override
  String historyAutomationRun(String name) {
    return 'Automatyzacja „$name” uruchomiona';
  }

  @override
  String historyAutomationPartial(String name, int failed) {
    return 'Automatyzacja „$name”: $failed akcji się nie udało';
  }

  @override
  String get deleteAccountTitle => 'Usuń konto';

  @override
  String get deleteAccount => 'Usuń konto…';

  @override
  String get deleteAccountInfo =>
      'Usuwa konto, profil i zdjęcie. Domy, w których jesteś sam, znikną razem z urządzeniami i historią; dom z innymi domownikami przejdzie na jednego z nich.';

  @override
  String get deleteAccountWarning =>
      'Tej operacji nie można cofnąć. Połączenia z SUPLA i eWeLink w Twoich domach zostaną usunięte razem z nimi.';

  @override
  String get deleteAccountConfirm => 'Rozumiem — chcę usunąć konto na zawsze';

  @override
  String get deleteAccountForever => 'Usuń na zawsze';

  @override
  String get termsUpdatedTitle => 'Zaktualizowaliśmy regulamin';

  @override
  String termsUpdatedBody(String date) {
    return 'Od $date obowiązuje nowa wersja regulaminu. Co się zmieniło:';
  }

  @override
  String get termsAccept => 'Akceptuję';

  @override
  String get voiceListening => 'Słucham…';

  @override
  String get voiceSpeak => 'Powiedz polecenie';

  @override
  String get voiceStop => 'Przestań słuchać';

  @override
  String get voiceRepliesOn => 'Czytaj odpowiedzi na głos';

  @override
  String get voiceRepliesOff => 'Nie czytaj odpowiedzi';

  @override
  String historyAutomationCreated(String name) {
    return 'Utworzono automatyzację „$name”';
  }

  @override
  String historyAutomationUpdated(String name) {
    return 'Zmieniono automatyzację „$name”';
  }

  @override
  String historyAutomationDeleted(String name) {
    return 'Usunięto automatyzację „$name”';
  }

  @override
  String historyAutomationEnabled(String name) {
    return 'Włączono automatyzację „$name”';
  }

  @override
  String historyAutomationDisabled(String name) {
    return 'Wyłączono automatyzację „$name”';
  }

  @override
  String get integrationImouDesc =>
      'Kamery i rejestratory Imou: podgląd na żywo i zdjęcie na kafelku bramy czy garażu.';

  @override
  String get integrationHikvisionDesc =>
      'Kamery i rejestratory Hikvision (Hik-Connect): podgląd na żywo i zdjęcie przy sterowaniu bramą.';

  @override
  String get cameraOffline => 'Kamera jest offline.';

  @override
  String get cameraNoImage => 'Nie udało się pobrać obrazu.';

  @override
  String get cameraImage => 'Obraz z kamery';

  @override
  String get cameraLive => 'NA ŻYWO';

  @override
  String get chartPickDate => 'Wybierz dzień';

  @override
  String chartUntil(String date) {
    return 'Do $date';
  }

  @override
  String get chartBackToNow => 'Wróć do teraz';

  @override
  String get chartZoomIn => 'Przybliż (Ctrl + kółko myszy)';

  @override
  String get chartZoomOut => 'Oddal';

  @override
  String get chartZoomReset => 'Cały zakres';

  @override
  String get chartPanLeft => 'Wcześniej';

  @override
  String get chartPanRight => 'Później';

  @override
  String get layoutEdit => 'Edytuj układ';

  @override
  String get layoutDone => 'Gotowe';

  @override
  String get layoutReset => 'Przywróć domyślny';

  @override
  String get layoutResize => 'Zmień rozmiar kafelka';

  @override
  String get layoutHint =>
      'Przeciągnij kafelek na miejsce innego, aby zmienić kolejność. Wszystkie kafelki mają ten sam rozmiar. Układ zapisuje się na Twoim koncie.';

  @override
  String get liveClosed => 'Zamknięte';

  @override
  String get liveOpen => 'Otwarte';

  @override
  String get liveOpening => 'Otwiera się…';

  @override
  String get liveClosing => 'Zamyka się…';

  @override
  String liveStopped(int p) {
    return 'Zatrzymane · otwarte $p%';
  }

  @override
  String get liveUnknown => 'Stan nieznany';

  @override
  String get liveShutterClosed => 'Zasłonięte';

  @override
  String get liveShutterOpen => 'Odsłonięte';

  @override
  String liveShutterPartial(int p) {
    return 'Zasłonięte w $p%';
  }

  @override
  String get liveShutterUp => 'Odsłania się…';

  @override
  String get liveShutterDown => 'Zasłania się…';

  @override
  String get liveNextUp => '↑ w górę';

  @override
  String get liveNextDown => '↓ w dół';

  @override
  String get liveNextStop => '■ stop';

  @override
  String get travelTitle => 'Czas otwierania';

  @override
  String get travelHint =>
      'Ile trwa pełne otwarcie. Z tego kafelek liczy, jak daleko jest brama w trakcie ruchu (czujnik podaje tylko otwarte / zamknięte).';

  @override
  String travelSeconds(int s) {
    return '$s s';
  }

  @override
  String get cameraWatchLive => 'Oglądaj na żywo';

  @override
  String get cameraRefresh => 'Odśwież obraz';

  @override
  String get cameraShow => 'Pokaż obraz z kamery';

  @override
  String get previewCamera => 'Kamera podglądu';

  @override
  String get previewCameraHint =>
      'Po poleceniu (np. otwórz bramę) na kafelku przez 30 s widać obraz z tej kamery.';

  @override
  String get previewCameraNone => 'Bez kamery';

  @override
  String get imouNotConfigured => 'Konto Imou nie jest skonfigurowane w Hubie.';

  @override
  String camerasAssigned(int count) {
    return 'Przypisano kamery: $count';
  }

  @override
  String get assignCamerasTitle => 'Kamery w tym domu';

  @override
  String get assignCamerasHint =>
      'Zaznacz kamery z Twojego konta instalatora, które mają być widoczne dla domowników.';

  @override
  String get noInstallerCameras =>
      'Na koncie instalatora nie ma kamer. Dodaj je w aplikacji producenta (np. Imou Life).';

  @override
  String get assignCameras => 'Przypisz kamery';

  @override
  String get changeCameras => 'Zmień kamery';

  @override
  String get camerasByInstaller => 'Kamery podłącza instalator Sviniarski.';

  @override
  String get connectImouAccount => 'Połącz konto Imou';

  @override
  String get imouLoginUnavailable =>
      'Logowanie kontem Imou jeszcze nie jest włączone.';

  @override
  String get imouConnectTitle => 'Konto Imou';

  @override
  String imouConnectedResult(int count, String snapshot) {
    return 'Połączono. Kamery: $count. $snapshot';
  }

  @override
  String get imouSnapshotOk => 'Obraz z kamer działa.';

  @override
  String imouSnapshotFailed(String code) {
    return 'Imou nie udostępnia obrazu dla tego połączenia (kod $code).';
  }

  @override
  String imouConnectedNoList(String code) {
    return 'Połączono, ale Imou nie pozwoliło pobrać listy kamer (kod $code).';
  }

  @override
  String get imouCodeInvalid =>
      'Logowanie Imou wygasło albo zostało przerwane. Spróbuj jeszcze raz.';

  @override
  String get ok => 'OK';

  @override
  String get liveStoppedShort => 'Zatrzymane';

  @override
  String get tileOpenLabel => 'otwarcia';

  @override
  String get tileHistoryActions => 'Działania';

  @override
  String get tileHistoryStates => 'Stany czujnika';

  @override
  String get tileHistoryEmpty => 'Brak wpisów z ostatnich 7 dni.';

  @override
  String get tileCameraPreview => 'Podgląd';

  @override
  String travelAuto(int s, int n) {
    return 'Zmierzone automatycznie z czujnika: $s s (ostatnie przejazdy: $n).';
  }

  @override
  String travelSystem(int open, int close) {
    return 'Z ustawień systemu: otwieranie $open s, zamykanie $close s.';
  }

  @override
  String travelDefault(int s) {
    return 'Domyślnie $s s. Po kilku zamknięciach z czujnikiem aplikacja sama zmierzy czas.';
  }

  @override
  String get travelManual => 'Ustawione ręcznie.';

  @override
  String get travelUseAuto => 'Szacuj automatycznie';

  @override
  String get startupTitle => 'Karta startowa';

  @override
  String get startupRemember => 'Otwieraj wybraną kartę przy starcie';

  @override
  String get startupRememberOn =>
      'Po uruchomieniu aplikacja otworzy kartę wybraną poniżej.';

  @override
  String get startupRememberOff =>
      'Wyłączone — aplikacja zawsze otwiera Pulpit.';

  @override
  String get startupLast => 'Ostatnio otwarta karta';

  @override
  String get startupLastHint => 'Wracasz tam, gdzie skończyłeś.';

  @override
  String get startupFavorite => 'Ulubiona karta';

  @override
  String get startupFavoriteHint =>
      'Zawsze ta sama karta, niezależnie od tego, gdzie skończyłeś.';

  @override
  String get startupFavoriteTab => 'Ulubiona karta';
}
