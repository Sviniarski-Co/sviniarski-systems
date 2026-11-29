import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_pl.dart';
import 'app_localizations_uk.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('pl'),
    Locale('uk'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In pl, this message translates to:
  /// **'Sviniarski Systems'**
  String get appTitle;

  /// No description provided for @motto.
  ///
  /// In pl, this message translates to:
  /// **'SYSTEMS'**
  String get motto;

  /// No description provided for @navDashboard.
  ///
  /// In pl, this message translates to:
  /// **'Pulpit'**
  String get navDashboard;

  /// No description provided for @navRooms.
  ///
  /// In pl, this message translates to:
  /// **'Pokoje'**
  String get navRooms;

  /// No description provided for @navDevices.
  ///
  /// In pl, this message translates to:
  /// **'Urządzenia'**
  String get navDevices;

  /// No description provided for @navAutomations.
  ///
  /// In pl, this message translates to:
  /// **'Sceny'**
  String get navAutomations;

  /// No description provided for @navIntegrations.
  ///
  /// In pl, this message translates to:
  /// **'Integracje'**
  String get navIntegrations;

  /// No description provided for @navSettings.
  ///
  /// In pl, this message translates to:
  /// **'Ustawienia'**
  String get navSettings;

  /// No description provided for @navMenu.
  ///
  /// In pl, this message translates to:
  /// **'Menu'**
  String get navMenu;

  /// No description provided for @a11yTitle.
  ///
  /// In pl, this message translates to:
  /// **'Dostępność'**
  String get a11yTitle;

  /// No description provided for @a11yTextSize.
  ///
  /// In pl, this message translates to:
  /// **'Rozmiar tekstu'**
  String get a11yTextSize;

  /// No description provided for @a11yTextSmaller.
  ///
  /// In pl, this message translates to:
  /// **'Zmniejsz tekst'**
  String get a11yTextSmaller;

  /// No description provided for @a11yTextLarger.
  ///
  /// In pl, this message translates to:
  /// **'Powiększ tekst'**
  String get a11yTextLarger;

  /// No description provided for @a11yTextReset.
  ///
  /// In pl, this message translates to:
  /// **'Domyślny rozmiar tekstu'**
  String get a11yTextReset;

  /// No description provided for @a11yUnderline.
  ///
  /// In pl, this message translates to:
  /// **'Podkreślaj cały tekst'**
  String get a11yUnderline;

  /// No description provided for @a11yHighContrast.
  ///
  /// In pl, this message translates to:
  /// **'Wysoki kontrast (żółty na czarnym)'**
  String get a11yHighContrast;

  /// No description provided for @a11yReduceMotion.
  ///
  /// In pl, this message translates to:
  /// **'Ogranicz animacje'**
  String get a11yReduceMotion;

  /// No description provided for @themeLabel.
  ///
  /// In pl, this message translates to:
  /// **'Motyw'**
  String get themeLabel;

  /// No description provided for @themeSystem.
  ///
  /// In pl, this message translates to:
  /// **'Systemowy'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In pl, this message translates to:
  /// **'Jasny'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In pl, this message translates to:
  /// **'Ciemny'**
  String get themeDark;

  /// No description provided for @themeBlack.
  ///
  /// In pl, this message translates to:
  /// **'Czarny (OLED)'**
  String get themeBlack;

  /// No description provided for @accentLabel.
  ///
  /// In pl, this message translates to:
  /// **'Kolor akcentu'**
  String get accentLabel;

  /// No description provided for @languageLabel.
  ///
  /// In pl, this message translates to:
  /// **'Język'**
  String get languageLabel;

  /// No description provided for @loginTitle.
  ///
  /// In pl, this message translates to:
  /// **'Witaj w domu'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In pl, this message translates to:
  /// **'Jedno konto. Wszystkie Twoje urządzenia. Na każdym ekranie.'**
  String get loginSubtitle;

  /// No description provided for @email.
  ///
  /// In pl, this message translates to:
  /// **'E-mail'**
  String get email;

  /// No description provided for @password.
  ///
  /// In pl, this message translates to:
  /// **'Hasło'**
  String get password;

  /// No description provided for @signIn.
  ///
  /// In pl, this message translates to:
  /// **'Zaloguj się'**
  String get signIn;

  /// No description provided for @signUp.
  ///
  /// In pl, this message translates to:
  /// **'Załóż konto'**
  String get signUp;

  /// No description provided for @noAccount.
  ///
  /// In pl, this message translates to:
  /// **'Nie masz konta? Załóż je'**
  String get noAccount;

  /// No description provided for @haveAccount.
  ///
  /// In pl, this message translates to:
  /// **'Masz już konto? Zaloguj się'**
  String get haveAccount;

  /// No description provided for @signOut.
  ///
  /// In pl, this message translates to:
  /// **'Wyloguj'**
  String get signOut;

  /// No description provided for @demoModeBanner.
  ///
  /// In pl, this message translates to:
  /// **'Tryb demo: backend Supabase nie jest jeszcze skonfigurowany. Możesz zalogować się dowolnym adresem e-mail.'**
  String get demoModeBanner;

  /// No description provided for @authErrorGeneric.
  ///
  /// In pl, this message translates to:
  /// **'Nie udało się zalogować. Sprawdź dane i spróbuj ponownie.'**
  String get authErrorGeneric;

  /// No description provided for @emailInvalid.
  ///
  /// In pl, this message translates to:
  /// **'Podaj poprawny adres e-mail'**
  String get emailInvalid;

  /// No description provided for @passwordTooShort.
  ///
  /// In pl, this message translates to:
  /// **'Hasło musi mieć co najmniej 8 znaków'**
  String get passwordTooShort;

  /// No description provided for @checkEmailConfirm.
  ///
  /// In pl, this message translates to:
  /// **'Sprawdź skrzynkę – wysłaliśmy link potwierdzający.'**
  String get checkEmailConfirm;

  /// No description provided for @dashboardGreeting.
  ///
  /// In pl, this message translates to:
  /// **'Dzień dobry, {name}'**
  String dashboardGreeting(String name);

  /// No description provided for @dashboardSubtitle.
  ///
  /// In pl, this message translates to:
  /// **'Oto Twój dom w jednym miejscu.'**
  String get dashboardSubtitle;

  /// No description provided for @statDevices.
  ///
  /// In pl, this message translates to:
  /// **'Urządzenia'**
  String get statDevices;

  /// No description provided for @statRooms.
  ///
  /// In pl, this message translates to:
  /// **'Pokoje'**
  String get statRooms;

  /// No description provided for @statIntegrations.
  ///
  /// In pl, this message translates to:
  /// **'Integracje'**
  String get statIntegrations;

  /// No description provided for @statAutomations.
  ///
  /// In pl, this message translates to:
  /// **'Automatyzacje'**
  String get statAutomations;

  /// No description provided for @dashboardEmptyTitle.
  ///
  /// In pl, this message translates to:
  /// **'Twój dom czeka na połączenie'**
  String get dashboardEmptyTitle;

  /// No description provided for @dashboardEmptyBody.
  ///
  /// In pl, this message translates to:
  /// **'Połącz swoje konta Supla i eWeLink. Urządzenia obu systemów pojawią się tutaj razem – w pokojach, scenach i automatyzacjach.'**
  String get dashboardEmptyBody;

  /// No description provided for @dashboardIdeaTitle.
  ///
  /// In pl, this message translates to:
  /// **'Czego nie zrobi żadna inna aplikacja'**
  String get dashboardIdeaTitle;

  /// No description provided for @dashboardIdeaBody.
  ///
  /// In pl, this message translates to:
  /// **'Czujnik z Supli może włączyć przekaźnik Sonoff. Jedna scena „Wychodzę” wyłączy wszystko – niezależnie od marki.'**
  String get dashboardIdeaBody;

  /// No description provided for @integrationsTitle.
  ///
  /// In pl, this message translates to:
  /// **'Integracje'**
  String get integrationsTitle;

  /// No description provided for @integrationsSubtitle.
  ///
  /// In pl, this message translates to:
  /// **'Połącz konto raz – będzie dostępne na wszystkich Twoich urządzeniach.'**
  String get integrationsSubtitle;

  /// No description provided for @integrationSuplaDesc.
  ///
  /// In pl, this message translates to:
  /// **'Polski system automatyki: przekaźniki, rolety, bramy, termometry, liczniki.'**
  String get integrationSuplaDesc;

  /// No description provided for @integrationEwelinkDesc.
  ///
  /// In pl, this message translates to:
  /// **'Urządzenia Sonoff i zgodne z eWeLink: gniazdka, przełączniki, czujniki.'**
  String get integrationEwelinkDesc;

  /// No description provided for @statusNotConnected.
  ///
  /// In pl, this message translates to:
  /// **'Niepołączone'**
  String get statusNotConnected;

  /// No description provided for @statusComingSoon.
  ///
  /// In pl, this message translates to:
  /// **'Wkrótce'**
  String get statusComingSoon;

  /// No description provided for @connect.
  ///
  /// In pl, this message translates to:
  /// **'Połącz'**
  String get connect;

  /// No description provided for @connectComingSoon.
  ///
  /// In pl, this message translates to:
  /// **'Łączenie z tą usługą pojawi się w kolejnej wersji.'**
  String get connectComingSoon;

  /// No description provided for @comingSoonTitle.
  ///
  /// In pl, this message translates to:
  /// **'Ta sekcja jest w budowie'**
  String get comingSoonTitle;

  /// No description provided for @comingSoonBody.
  ///
  /// In pl, this message translates to:
  /// **'Pojawi się, gdy połączysz pierwsze integracje.'**
  String get comingSoonBody;

  /// No description provided for @assistantTitle.
  ///
  /// In pl, this message translates to:
  /// **'Asystent'**
  String get assistantTitle;

  /// No description provided for @assistantOpen.
  ///
  /// In pl, this message translates to:
  /// **'Otwórz asystenta'**
  String get assistantOpen;

  /// No description provided for @assistantClose.
  ///
  /// In pl, this message translates to:
  /// **'Zamknij asystenta'**
  String get assistantClose;

  /// No description provided for @assistantGreeting.
  ///
  /// In pl, this message translates to:
  /// **'Cześć! Pomogę Ci sterować domem i znaleźć to, czego szukasz. Spróbuj: „uruchom scenę Dobranoc”, „włącz światło w salonie”, „pokaż kuchnię”, „połącz Supla”, „wysoki kontrast”.'**
  String get assistantGreeting;

  /// No description provided for @assistantHint.
  ///
  /// In pl, this message translates to:
  /// **'Napisz, czego szukasz…'**
  String get assistantHint;

  /// No description provided for @assistantSend.
  ///
  /// In pl, this message translates to:
  /// **'Wyślij'**
  String get assistantSend;

  /// No description provided for @assistantNotUnderstood.
  ///
  /// In pl, this message translates to:
  /// **'Jeszcze tego nie rozumiem. Spróbuj prościej, np. „włącz światło w kuchni” albo „uruchom scenę Dobranoc”.'**
  String get assistantNotUnderstood;

  /// No description provided for @assistantNavigating.
  ///
  /// In pl, this message translates to:
  /// **'Przenoszę Cię do: {target}'**
  String assistantNavigating(String target);

  /// No description provided for @assistantDone.
  ///
  /// In pl, this message translates to:
  /// **'Gotowe!'**
  String get assistantDone;

  /// No description provided for @settingsAccount.
  ///
  /// In pl, this message translates to:
  /// **'Konto'**
  String get settingsAccount;

  /// No description provided for @settingsAppearance.
  ///
  /// In pl, this message translates to:
  /// **'Wygląd i dostępność'**
  String get settingsAppearance;

  /// No description provided for @settingsAbout.
  ///
  /// In pl, this message translates to:
  /// **'O aplikacji'**
  String get settingsAbout;

  /// No description provided for @settingsVersion.
  ///
  /// In pl, this message translates to:
  /// **'Wersja {version}'**
  String settingsVersion(String version);

  /// No description provided for @updateAvailable.
  ///
  /// In pl, this message translates to:
  /// **'Dostępna jest nowa wersja {version}'**
  String updateAvailable(String version);

  /// No description provided for @updateDownload.
  ///
  /// In pl, this message translates to:
  /// **'Pobierz'**
  String get updateDownload;

  /// No description provided for @devicesEmptyTitle.
  ///
  /// In pl, this message translates to:
  /// **'Brak urządzeń'**
  String get devicesEmptyTitle;

  /// No description provided for @devicesEmptyBody.
  ///
  /// In pl, this message translates to:
  /// **'Połącz integrację, a urządzenia pojawią się tutaj automatycznie.'**
  String get devicesEmptyBody;

  /// No description provided for @filterAll.
  ///
  /// In pl, this message translates to:
  /// **'Wszystkie'**
  String get filterAll;

  /// No description provided for @deviceOffline.
  ///
  /// In pl, this message translates to:
  /// **'Offline'**
  String get deviceOffline;

  /// No description provided for @deviceOn.
  ///
  /// In pl, this message translates to:
  /// **'Włączone'**
  String get deviceOn;

  /// No description provided for @deviceOff.
  ///
  /// In pl, this message translates to:
  /// **'Wyłączone'**
  String get deviceOff;

  /// No description provided for @brightnessLabel.
  ///
  /// In pl, this message translates to:
  /// **'Jasność'**
  String get brightnessLabel;

  /// No description provided for @positionOpen.
  ///
  /// In pl, this message translates to:
  /// **'Otwarcie {value}%'**
  String positionOpen(int value);

  /// No description provided for @actionOpen.
  ///
  /// In pl, this message translates to:
  /// **'Otwórz'**
  String get actionOpen;

  /// No description provided for @actionClose.
  ///
  /// In pl, this message translates to:
  /// **'Zamknij'**
  String get actionClose;

  /// No description provided for @actionStop.
  ///
  /// In pl, this message translates to:
  /// **'Stop'**
  String get actionStop;

  /// No description provided for @actionOpenClose.
  ///
  /// In pl, this message translates to:
  /// **'Otwórz / zamknij'**
  String get actionOpenClose;

  /// No description provided for @stateClosed.
  ///
  /// In pl, this message translates to:
  /// **'Zamknięte'**
  String get stateClosed;

  /// No description provided for @stateOpen.
  ///
  /// In pl, this message translates to:
  /// **'Otwarte'**
  String get stateOpen;

  /// No description provided for @humidityLabel.
  ///
  /// In pl, this message translates to:
  /// **'Wilgotność {value}%'**
  String humidityLabel(String value);

  /// No description provided for @powerLabel.
  ///
  /// In pl, this message translates to:
  /// **'Moc chwilowa'**
  String get powerLabel;

  /// No description provided for @commandFailed.
  ///
  /// In pl, this message translates to:
  /// **'Nie udało się wysłać polecenia'**
  String get commandFailed;

  /// No description provided for @statusConnected.
  ///
  /// In pl, this message translates to:
  /// **'Połączone'**
  String get statusConnected;

  /// No description provided for @statusError.
  ///
  /// In pl, this message translates to:
  /// **'Błąd synchronizacji'**
  String get statusError;

  /// No description provided for @disconnect.
  ///
  /// In pl, this message translates to:
  /// **'Rozłącz'**
  String get disconnect;

  /// No description provided for @disconnectConfirm.
  ///
  /// In pl, this message translates to:
  /// **'Rozłączyć {provider}? Urządzenia tej marki znikną z aplikacji (w {provider} nic się nie zmieni).'**
  String disconnectConfirm(String provider);

  /// No description provided for @devicesCount.
  ///
  /// In pl, this message translates to:
  /// **'{count, plural, =0{brak urządzeń} =1{1 urządzenie} few{{count} urządzenia} many{{count} urządzeń} other{{count} urządzeń}}'**
  String devicesCount(num count);

  /// No description provided for @connectTitle.
  ///
  /// In pl, this message translates to:
  /// **'Połącz {provider}'**
  String connectTitle(String provider);

  /// No description provided for @connectOAuth.
  ///
  /// In pl, this message translates to:
  /// **'Zaloguj przez {provider}'**
  String connectOAuth(String provider);

  /// No description provided for @connectOAuthHint.
  ///
  /// In pl, this message translates to:
  /// **'Najwygodniej: zaloguj się na swoje konto i zatwierdź dostęp.'**
  String get connectOAuthHint;

  /// No description provided for @oauthSoon.
  ///
  /// In pl, this message translates to:
  /// **'Logowanie przez {provider} będzie dostępne wkrótce.'**
  String oauthSoon(String provider);

  /// No description provided for @oauthUnavailable.
  ///
  /// In pl, this message translates to:
  /// **'Logowanie przez {provider} będzie dostępne po zarejestrowaniu aplikacji. Na razie użyj tokenu poniżej.'**
  String oauthUnavailable(String provider);

  /// No description provided for @orUseToken.
  ///
  /// In pl, this message translates to:
  /// **'albo wklej token osobisty'**
  String get orUseToken;

  /// No description provided for @tokenLabel.
  ///
  /// In pl, this message translates to:
  /// **'Token dostępu'**
  String get tokenLabel;

  /// No description provided for @suplaTokenHelp.
  ///
  /// In pl, this message translates to:
  /// **'Supla Cloud → Moje konto → Integracje → Tokeny dostępu. Zaznacz: kanały (odczyt i wykonywanie akcji), urządzenia (odczyt), konto (odczyt).'**
  String get suplaTokenHelp;

  /// No description provided for @tokenInvalid.
  ///
  /// In pl, this message translates to:
  /// **'To nie wygląda na token Supli'**
  String get tokenInvalid;

  /// No description provided for @cancel.
  ///
  /// In pl, this message translates to:
  /// **'Anuluj'**
  String get cancel;

  /// No description provided for @connectedSnack.
  ///
  /// In pl, this message translates to:
  /// **'Połączono {provider}'**
  String connectedSnack(String provider);

  /// No description provided for @connectFailed.
  ///
  /// In pl, this message translates to:
  /// **'Nie udało się połączyć: {reason}'**
  String connectFailed(String reason);

  /// No description provided for @errTokenRejected.
  ///
  /// In pl, this message translates to:
  /// **'Supla odrzuciła token – sprawdź uprawnienia'**
  String get errTokenRejected;

  /// No description provided for @errHubUnreachable.
  ///
  /// In pl, this message translates to:
  /// **'brak połączenia z Hubem'**
  String get errHubUnreachable;

  /// No description provided for @yourDevices.
  ///
  /// In pl, this message translates to:
  /// **'Twoje urządzenia'**
  String get yourDevices;

  /// No description provided for @seeAll.
  ///
  /// In pl, this message translates to:
  /// **'Zobacz wszystkie'**
  String get seeAll;

  /// No description provided for @accountLabel.
  ///
  /// In pl, this message translates to:
  /// **'Konto: {label}'**
  String accountLabel(String label);

  /// No description provided for @assistantDeviceDone.
  ///
  /// In pl, this message translates to:
  /// **'{device}: gotowe'**
  String assistantDeviceDone(String device);

  /// No description provided for @integrationDemoDesc.
  ///
  /// In pl, this message translates to:
  /// **'Przykładowe urządzenia – wypróbuj aplikację, zanim podłączysz własne.'**
  String get integrationDemoDesc;

  /// No description provided for @roleOwner.
  ///
  /// In pl, this message translates to:
  /// **'Właściciel'**
  String get roleOwner;

  /// No description provided for @roleAdmin.
  ///
  /// In pl, this message translates to:
  /// **'Administrator'**
  String get roleAdmin;

  /// No description provided for @roleMember.
  ///
  /// In pl, this message translates to:
  /// **'Domownik'**
  String get roleMember;

  /// No description provided for @roleGuest.
  ///
  /// In pl, this message translates to:
  /// **'Gość (tylko podgląd)'**
  String get roleGuest;

  /// No description provided for @roleChild.
  ///
  /// In pl, this message translates to:
  /// **'Dziecko'**
  String get roleChild;

  /// No description provided for @cmdOn.
  ///
  /// In pl, this message translates to:
  /// **'Włącz'**
  String get cmdOn;

  /// No description provided for @cmdOff.
  ///
  /// In pl, this message translates to:
  /// **'Wyłącz'**
  String get cmdOff;

  /// No description provided for @cmdToggle.
  ///
  /// In pl, this message translates to:
  /// **'Przełącz'**
  String get cmdToggle;

  /// No description provided for @cmdBrightness.
  ///
  /// In pl, this message translates to:
  /// **'Jasność {value}%'**
  String cmdBrightness(int value);

  /// No description provided for @cmdOpen.
  ///
  /// In pl, this message translates to:
  /// **'Otwórz w pełni'**
  String get cmdOpen;

  /// No description provided for @cmdClose.
  ///
  /// In pl, this message translates to:
  /// **'Zamknij w pełni'**
  String get cmdClose;

  /// No description provided for @delete.
  ///
  /// In pl, this message translates to:
  /// **'Usuń'**
  String get delete;

  /// No description provided for @save.
  ///
  /// In pl, this message translates to:
  /// **'Zapisz'**
  String get save;

  /// No description provided for @rename.
  ///
  /// In pl, this message translates to:
  /// **'Zmień nazwę'**
  String get rename;

  /// No description provided for @nameRequired.
  ///
  /// In pl, this message translates to:
  /// **'Podaj nazwę'**
  String get nameRequired;

  /// No description provided for @genericError.
  ///
  /// In pl, this message translates to:
  /// **'Coś poszło nie tak. Spróbuj ponownie.'**
  String get genericError;

  /// No description provided for @iconLabel.
  ///
  /// In pl, this message translates to:
  /// **'Ikona'**
  String get iconLabel;

  /// No description provided for @addRoom.
  ///
  /// In pl, this message translates to:
  /// **'Dodaj pokój'**
  String get addRoom;

  /// No description provided for @roomName.
  ///
  /// In pl, this message translates to:
  /// **'Nazwa pokoju'**
  String get roomName;

  /// No description provided for @noRoom.
  ///
  /// In pl, this message translates to:
  /// **'Bez pokoju'**
  String get noRoom;

  /// No description provided for @roomsEmptyTitle.
  ///
  /// In pl, this message translates to:
  /// **'Nie masz jeszcze pokoi'**
  String get roomsEmptyTitle;

  /// No description provided for @roomsEmptyBody.
  ///
  /// In pl, this message translates to:
  /// **'Dodaj pokoje i przypisz do nich urządzenia – łatwiej będzie je znaleźć, a asystent zrozumie „pokaż kuchnię”.'**
  String get roomsEmptyBody;

  /// No description provided for @roomActive.
  ///
  /// In pl, this message translates to:
  /// **'aktywne: {count}'**
  String roomActive(int count);

  /// No description provided for @roomNotFound.
  ///
  /// In pl, this message translates to:
  /// **'Nie znaleziono pokoju.'**
  String get roomNotFound;

  /// No description provided for @roomEmpty.
  ///
  /// In pl, this message translates to:
  /// **'W tym pokoju nie ma jeszcze urządzeń.'**
  String get roomEmpty;

  /// No description provided for @assignDevices.
  ///
  /// In pl, this message translates to:
  /// **'Przypisz urządzenia'**
  String get assignDevices;

  /// No description provided for @deleteRoomConfirm.
  ///
  /// In pl, this message translates to:
  /// **'Usunąć pokój {name}? Urządzenia zostaną, tylko bez przypisanego pokoju.'**
  String deleteRoomConfirm(String name);

  /// No description provided for @deviceOptions.
  ///
  /// In pl, this message translates to:
  /// **'Opcje urządzenia'**
  String get deviceOptions;

  /// No description provided for @renameDevice.
  ///
  /// In pl, this message translates to:
  /// **'Zmień nazwę'**
  String get renameDevice;

  /// No description provided for @deviceName.
  ///
  /// In pl, this message translates to:
  /// **'Nazwa urządzenia'**
  String get deviceName;

  /// No description provided for @favoriteAdd.
  ///
  /// In pl, this message translates to:
  /// **'Dodaj do ulubionych'**
  String get favoriteAdd;

  /// No description provided for @favoriteRemove.
  ///
  /// In pl, this message translates to:
  /// **'Usuń z ulubionych'**
  String get favoriteRemove;

  /// No description provided for @favoritesTitle.
  ///
  /// In pl, this message translates to:
  /// **'Ulubione'**
  String get favoritesTitle;

  /// No description provided for @moveToRoom.
  ///
  /// In pl, this message translates to:
  /// **'Przenieś do pokoju'**
  String get moveToRoom;

  /// No description provided for @scenesTitle.
  ///
  /// In pl, this message translates to:
  /// **'Sceny'**
  String get scenesTitle;

  /// No description provided for @scenesSubtitle.
  ///
  /// In pl, this message translates to:
  /// **'Jedno dotknięcie – wiele urządzeń naraz, niezależnie od marki.'**
  String get scenesSubtitle;

  /// No description provided for @scenesEmptyTitle.
  ///
  /// In pl, this message translates to:
  /// **'Nie masz jeszcze scen'**
  String get scenesEmptyTitle;

  /// No description provided for @scenesEmptyBody.
  ///
  /// In pl, this message translates to:
  /// **'Utwórz scenę, np. „Dobranoc” – zgasi światła i zamknie rolety jednym dotknięciem.'**
  String get scenesEmptyBody;

  /// No description provided for @newScene.
  ///
  /// In pl, this message translates to:
  /// **'Nowa scena'**
  String get newScene;

  /// No description provided for @editScene.
  ///
  /// In pl, this message translates to:
  /// **'Edytuj scenę'**
  String get editScene;

  /// No description provided for @sceneName.
  ///
  /// In pl, this message translates to:
  /// **'Nazwa sceny'**
  String get sceneName;

  /// No description provided for @sceneActions.
  ///
  /// In pl, this message translates to:
  /// **'Co ma się stać'**
  String get sceneActions;

  /// No description provided for @sceneFromCurrent.
  ///
  /// In pl, this message translates to:
  /// **'Wypełnij obecnym stanem'**
  String get sceneFromCurrent;

  /// No description provided for @sceneFromCurrentHint.
  ///
  /// In pl, this message translates to:
  /// **'Ustaw dom tak, jak lubisz, i zapisz to jako scenę jednym kliknięciem.'**
  String get sceneFromCurrentHint;

  /// No description provided for @sceneNoActions.
  ///
  /// In pl, this message translates to:
  /// **'Wybierz przynajmniej jedno urządzenie.'**
  String get sceneNoActions;

  /// No description provided for @sceneActionsCount.
  ///
  /// In pl, this message translates to:
  /// **'{count, plural, =0{brak akcji} =1{1 akcja} few{{count} akcje} many{{count} akcji} other{{count} akcji}}'**
  String sceneActionsCount(num count);

  /// No description provided for @sceneRan.
  ///
  /// In pl, this message translates to:
  /// **'Scena „{name}” uruchomiona'**
  String sceneRan(String name);

  /// No description provided for @sceneRanPartial.
  ///
  /// In pl, this message translates to:
  /// **'Scena „{name}”: {failed} z {total} poleceń się nie powiodło'**
  String sceneRanPartial(String name, int failed, int total);

  /// No description provided for @deleteSceneConfirm.
  ///
  /// In pl, this message translates to:
  /// **'Usunąć scenę {name}?'**
  String deleteSceneConfirm(String name);

  /// No description provided for @automationsComingTitle.
  ///
  /// In pl, this message translates to:
  /// **'Automatyzacje – wkrótce'**
  String get automationsComingTitle;

  /// No description provided for @automationsComingBody.
  ///
  /// In pl, this message translates to:
  /// **'Reguły „jeśli → to” między markami, np. czujnik Supli włącza gniazdko Sonoff.'**
  String get automationsComingBody;

  /// No description provided for @settingsHome.
  ///
  /// In pl, this message translates to:
  /// **'Dom i domownicy'**
  String get settingsHome;

  /// No description provided for @homeName.
  ///
  /// In pl, this message translates to:
  /// **'Nazwa domu'**
  String get homeName;

  /// No description provided for @homesLabel.
  ///
  /// In pl, this message translates to:
  /// **'Twoje domy'**
  String get homesLabel;

  /// No description provided for @membersTitle.
  ///
  /// In pl, this message translates to:
  /// **'Domownicy'**
  String get membersTitle;

  /// No description provided for @you.
  ///
  /// In pl, this message translates to:
  /// **'(Ty)'**
  String get you;

  /// No description provided for @removeMember.
  ///
  /// In pl, this message translates to:
  /// **'Usuń z domu'**
  String get removeMember;

  /// No description provided for @removeMemberConfirm.
  ///
  /// In pl, this message translates to:
  /// **'Usunąć {name} z domu?'**
  String removeMemberConfirm(String name);

  /// No description provided for @inviteMember.
  ///
  /// In pl, this message translates to:
  /// **'Zaproś domownika'**
  String get inviteMember;

  /// No description provided for @inviteRole.
  ///
  /// In pl, this message translates to:
  /// **'Jaką rolę ma mieć?'**
  String get inviteRole;

  /// No description provided for @inviteCodeTitle.
  ///
  /// In pl, this message translates to:
  /// **'Kod zaproszenia'**
  String get inviteCodeTitle;

  /// No description provided for @inviteCodeBody.
  ///
  /// In pl, this message translates to:
  /// **'Przekaż ten kod domownikowi. Wpisze go w Ustawieniach → Dołącz do domu. Kod jest jednorazowy i ważny 7 dni.'**
  String get inviteCodeBody;

  /// No description provided for @copy.
  ///
  /// In pl, this message translates to:
  /// **'Kopiuj'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In pl, this message translates to:
  /// **'Skopiowano'**
  String get copied;

  /// No description provided for @joinHome.
  ///
  /// In pl, this message translates to:
  /// **'Dołącz do domu'**
  String get joinHome;

  /// No description provided for @inviteCodeLabel.
  ///
  /// In pl, this message translates to:
  /// **'Kod zaproszenia'**
  String get inviteCodeLabel;

  /// No description provided for @joinedHome.
  ///
  /// In pl, this message translates to:
  /// **'Dołączono do domu'**
  String get joinedHome;

  /// No description provided for @inviteInvalid.
  ///
  /// In pl, this message translates to:
  /// **'Kod jest nieprawidłowy, wykorzystany albo wygasł.'**
  String get inviteInvalid;

  /// No description provided for @leaveHome.
  ///
  /// In pl, this message translates to:
  /// **'Opuść dom'**
  String get leaveHome;

  /// No description provided for @leaveHomeConfirm.
  ///
  /// In pl, this message translates to:
  /// **'Opuścić dom {name}? Stracisz dostęp do jego urządzeń.'**
  String leaveHomeConfirm(String name);

  /// No description provided for @assistantSceneDone.
  ///
  /// In pl, this message translates to:
  /// **'Uruchamiam scenę „{name}”'**
  String assistantSceneDone(String name);

  /// No description provided for @assistantSubtitle.
  ///
  /// In pl, this message translates to:
  /// **'AI · bez Twoich danych osobowych'**
  String get assistantSubtitle;

  /// No description provided for @assistantThinking.
  ///
  /// In pl, this message translates to:
  /// **'Myślę…'**
  String get assistantThinking;

  /// No description provided for @assistantRateLimited.
  ///
  /// In pl, this message translates to:
  /// **'Dużo pytań naraz – spróbuj za kilka minut.'**
  String get assistantRateLimited;

  /// No description provided for @assistantAiUnavailable.
  ///
  /// In pl, this message translates to:
  /// **'Asystent AI jest chwilowo niedostępny. Proste polecenia nadal działają.'**
  String get assistantAiUnavailable;

  /// No description provided for @assistantNoPermission.
  ///
  /// In pl, this message translates to:
  /// **'Nie masz uprawnień do sterowania w tym domu.'**
  String get assistantNoPermission;

  /// No description provided for @assistantActionsFailed.
  ///
  /// In pl, this message translates to:
  /// **'Nie udało się wykonać poleceń: {count}'**
  String assistantActionsFailed(int count);

  /// No description provided for @gateClosed.
  ///
  /// In pl, this message translates to:
  /// **'Zamknięta'**
  String get gateClosed;

  /// No description provided for @gateOpen.
  ///
  /// In pl, this message translates to:
  /// **'Otwarta'**
  String get gateOpen;

  /// No description provided for @gatePartial.
  ///
  /// In pl, this message translates to:
  /// **'Częściowo otwarta'**
  String get gatePartial;

  /// No description provided for @gateUnknown.
  ///
  /// In pl, this message translates to:
  /// **'Stan nieznany (brak czujnika)'**
  String get gateUnknown;

  /// No description provided for @actionStep.
  ///
  /// In pl, this message translates to:
  /// **'Krok'**
  String get actionStep;

  /// No description provided for @actionStepHint.
  ///
  /// In pl, this message translates to:
  /// **'Każde naciśnięcie: otwórz → stop → zamknij → stop'**
  String get actionStepHint;

  /// No description provided for @commandSent.
  ///
  /// In pl, this message translates to:
  /// **'Wysłano polecenie'**
  String get commandSent;

  /// No description provided for @calibrating.
  ///
  /// In pl, this message translates to:
  /// **'Kalibracja…'**
  String get calibrating;

  /// No description provided for @detectedYes.
  ///
  /// In pl, this message translates to:
  /// **'Wykryto'**
  String get detectedYes;

  /// No description provided for @detectedNo.
  ///
  /// In pl, this message translates to:
  /// **'Brak'**
  String get detectedNo;

  /// No description provided for @colorLabel.
  ///
  /// In pl, this message translates to:
  /// **'Kolor'**
  String get colorLabel;

  /// No description provided for @chooseColor.
  ///
  /// In pl, this message translates to:
  /// **'Wybierz kolor'**
  String get chooseColor;

  /// No description provided for @energyTotal.
  ///
  /// In pl, this message translates to:
  /// **'Energia pobrana'**
  String get energyTotal;

  /// No description provided for @energyReturned.
  ///
  /// In pl, this message translates to:
  /// **'Energia oddana'**
  String get energyReturned;

  /// No description provided for @energyReactive.
  ///
  /// In pl, this message translates to:
  /// **'Energia bierna'**
  String get energyReactive;

  /// No description provided for @costLabel.
  ///
  /// In pl, this message translates to:
  /// **'Koszt'**
  String get costLabel;

  /// No description provided for @pricePerUnit.
  ///
  /// In pl, this message translates to:
  /// **'Cena za jednostkę'**
  String get pricePerUnit;

  /// No description provided for @readingsTitle.
  ///
  /// In pl, this message translates to:
  /// **'Odczyty'**
  String get readingsTitle;

  /// No description provided for @phasesTitle.
  ///
  /// In pl, this message translates to:
  /// **'Fazy'**
  String get phasesTitle;

  /// No description provided for @phaseLabel.
  ///
  /// In pl, this message translates to:
  /// **'Faza {n}'**
  String phaseLabel(int n);

  /// No description provided for @voltageLabel.
  ///
  /// In pl, this message translates to:
  /// **'Napięcie'**
  String get voltageLabel;

  /// No description provided for @currentLabel.
  ///
  /// In pl, this message translates to:
  /// **'Prąd'**
  String get currentLabel;

  /// No description provided for @reactivePower.
  ///
  /// In pl, this message translates to:
  /// **'Moc bierna'**
  String get reactivePower;

  /// No description provided for @apparentPower.
  ///
  /// In pl, this message translates to:
  /// **'Moc pozorna'**
  String get apparentPower;

  /// No description provided for @powerFactor.
  ///
  /// In pl, this message translates to:
  /// **'Współczynnik mocy (cos φ)'**
  String get powerFactor;

  /// No description provided for @phaseAngle.
  ///
  /// In pl, this message translates to:
  /// **'Kąt fazowy'**
  String get phaseAngle;

  /// No description provided for @frequencyLabel.
  ///
  /// In pl, this message translates to:
  /// **'Częstotliwość'**
  String get frequencyLabel;

  /// No description provided for @meterReading.
  ///
  /// In pl, this message translates to:
  /// **'Stan licznika'**
  String get meterReading;

  /// No description provided for @impulses.
  ///
  /// In pl, this message translates to:
  /// **'Impulsy'**
  String get impulses;

  /// No description provided for @impulsesPerUnit.
  ///
  /// In pl, this message translates to:
  /// **'Impulsów na jednostkę'**
  String get impulsesPerUnit;

  /// No description provided for @rawState.
  ///
  /// In pl, this message translates to:
  /// **'Stan urządzenia'**
  String get rawState;

  /// No description provided for @rawStateCount.
  ///
  /// In pl, this message translates to:
  /// **'Szczegóły: {count} wartości'**
  String rawStateCount(int count);

  /// No description provided for @details.
  ///
  /// In pl, this message translates to:
  /// **'Szczegóły'**
  String get details;

  /// No description provided for @deviceOnline.
  ///
  /// In pl, this message translates to:
  /// **'Online'**
  String get deviceOnline;

  /// No description provided for @historyTitle.
  ///
  /// In pl, this message translates to:
  /// **'Historia'**
  String get historyTitle;

  /// No description provided for @range24h.
  ///
  /// In pl, this message translates to:
  /// **'24 h'**
  String get range24h;

  /// No description provided for @range7d.
  ///
  /// In pl, this message translates to:
  /// **'7 dni'**
  String get range7d;

  /// No description provided for @range30d.
  ///
  /// In pl, this message translates to:
  /// **'30 dni'**
  String get range30d;

  /// No description provided for @noHistory.
  ///
  /// In pl, this message translates to:
  /// **'Brak danych historii. Odczyty zapisują się co 5 minut – wykres pojawi się wkrótce.'**
  String get noHistory;

  /// No description provided for @dailyUsage.
  ///
  /// In pl, this message translates to:
  /// **'Zużycie dzienne'**
  String get dailyUsage;

  /// No description provided for @usedInRange.
  ///
  /// In pl, this message translates to:
  /// **'Zużycie w okresie'**
  String get usedInRange;

  /// No description provided for @averageLabel.
  ///
  /// In pl, this message translates to:
  /// **'Średnio'**
  String get averageLabel;

  /// No description provided for @minLabel.
  ///
  /// In pl, this message translates to:
  /// **'Minimum'**
  String get minLabel;

  /// No description provided for @maxLabel.
  ///
  /// In pl, this message translates to:
  /// **'Maksimum'**
  String get maxLabel;

  /// No description provided for @forecastTitle.
  ///
  /// In pl, this message translates to:
  /// **'Prognoza zużycia'**
  String get forecastTitle;

  /// No description provided for @todayLabel.
  ///
  /// In pl, this message translates to:
  /// **'Dziś'**
  String get todayLabel;

  /// No description provided for @monthLabel.
  ///
  /// In pl, this message translates to:
  /// **'Ten miesiąc'**
  String get monthLabel;

  /// No description provided for @forecastLabel.
  ///
  /// In pl, this message translates to:
  /// **'prognoza'**
  String get forecastLabel;

  /// No description provided for @soFarLabel.
  ///
  /// In pl, this message translates to:
  /// **'Dotychczas'**
  String get soFarLabel;

  /// No description provided for @confidenceLow.
  ///
  /// In pl, this message translates to:
  /// **'Prognoza orientacyjna – mniej niż tydzień historii.'**
  String get confidenceLow;

  /// No description provided for @confidenceMedium.
  ///
  /// In pl, this message translates to:
  /// **'Prognoza poprawi się po 3 tygodniach historii.'**
  String get confidenceMedium;

  /// No description provided for @partialHistoryNote.
  ///
  /// In pl, this message translates to:
  /// **'Historia obejmuje tylko część miesiąca, więc „dotychczas” może być zaniżone.'**
  String get partialHistoryNote;

  /// No description provided for @anomaliesTitle.
  ///
  /// In pl, this message translates to:
  /// **'Nietypowe zużycie'**
  String get anomaliesTitle;

  /// No description provided for @noAnomalies.
  ///
  /// In pl, this message translates to:
  /// **'Brak nietypowego zużycia w tym okresie.'**
  String get noAnomalies;

  /// No description provided for @anomalyDetail.
  ///
  /// In pl, this message translates to:
  /// **'Szczyt {peak}, zwykle o tej porze {expected}'**
  String anomalyDetail(String peak, String expected);

  /// No description provided for @phasesChart.
  ///
  /// In pl, this message translates to:
  /// **'Fazy w czasie'**
  String get phasesChart;

  /// No description provided for @dailyCounter.
  ///
  /// In pl, this message translates to:
  /// **'Zużycie dzienne'**
  String get dailyCounter;

  /// No description provided for @dailyTemperature.
  ///
  /// In pl, this message translates to:
  /// **'Temperatura dzienna (min–max)'**
  String get dailyTemperature;

  /// No description provided for @humidityChart.
  ///
  /// In pl, this message translates to:
  /// **'Wilgotność'**
  String get humidityChart;

  /// No description provided for @profileTitle.
  ///
  /// In pl, this message translates to:
  /// **'Typowy dzień (średnia moc w każdej godzinie)'**
  String get profileTitle;

  /// No description provided for @weekdays.
  ///
  /// In pl, this message translates to:
  /// **'Dni robocze'**
  String get weekdays;

  /// No description provided for @weekend.
  ///
  /// In pl, this message translates to:
  /// **'Weekend'**
  String get weekend;

  /// No description provided for @analyticsUnavailable.
  ///
  /// In pl, this message translates to:
  /// **'Analityka jest chwilowo niedostępna.'**
  String get analyticsUnavailable;

  /// No description provided for @openSettings.
  ///
  /// In pl, this message translates to:
  /// **'Ustawienia konta'**
  String get openSettings;

  /// No description provided for @changePhoto.
  ///
  /// In pl, this message translates to:
  /// **'Zmień zdjęcie'**
  String get changePhoto;

  /// No description provided for @removePhoto.
  ///
  /// In pl, this message translates to:
  /// **'Usuń zdjęcie'**
  String get removePhoto;

  /// No description provided for @photoHint.
  ///
  /// In pl, this message translates to:
  /// **'PNG, JPG lub WebP, maks. 2 MB. Widzą je domownicy.'**
  String get photoHint;

  /// No description provided for @photoTooLarge.
  ///
  /// In pl, this message translates to:
  /// **'Zdjęcie jest za duże (maks. 2 MB).'**
  String get photoTooLarge;

  /// No description provided for @photoUpdated.
  ///
  /// In pl, this message translates to:
  /// **'Zapisano zdjęcie'**
  String get photoUpdated;

  /// No description provided for @nickname.
  ///
  /// In pl, this message translates to:
  /// **'Nick'**
  String get nickname;

  /// No description provided for @nicknameHint.
  ///
  /// In pl, this message translates to:
  /// **'Tak będą Cię widzieć domownicy'**
  String get nicknameHint;

  /// No description provided for @nicknameInvalid.
  ///
  /// In pl, this message translates to:
  /// **'Nick musi mieć od 2 do 40 znaków'**
  String get nicknameInvalid;

  /// No description provided for @saved.
  ///
  /// In pl, this message translates to:
  /// **'Zapisano'**
  String get saved;

  /// No description provided for @changeEmail.
  ///
  /// In pl, this message translates to:
  /// **'Zmień e-mail'**
  String get changeEmail;

  /// No description provided for @newEmail.
  ///
  /// In pl, this message translates to:
  /// **'Nowy adres e-mail'**
  String get newEmail;

  /// No description provided for @emailChangeSent.
  ///
  /// In pl, this message translates to:
  /// **'Wysłaliśmy link potwierdzający na {email}. Adres zmieni się po kliknięciu w link (Supabase może też poprosić o potwierdzenie na obecnym adresie).'**
  String emailChangeSent(String email);

  /// No description provided for @changePassword.
  ///
  /// In pl, this message translates to:
  /// **'Zmień hasło'**
  String get changePassword;

  /// No description provided for @currentPassword.
  ///
  /// In pl, this message translates to:
  /// **'Obecne hasło'**
  String get currentPassword;

  /// No description provided for @newPassword.
  ///
  /// In pl, this message translates to:
  /// **'Nowe hasło'**
  String get newPassword;

  /// No description provided for @repeatPassword.
  ///
  /// In pl, this message translates to:
  /// **'Powtórz nowe hasło'**
  String get repeatPassword;

  /// No description provided for @passwordsDontMatch.
  ///
  /// In pl, this message translates to:
  /// **'Hasła się nie zgadzają'**
  String get passwordsDontMatch;

  /// No description provided for @wrongPassword.
  ///
  /// In pl, this message translates to:
  /// **'Obecne hasło jest nieprawidłowe'**
  String get wrongPassword;

  /// No description provided for @passwordChanged.
  ///
  /// In pl, this message translates to:
  /// **'Hasło zostało zmienione'**
  String get passwordChanged;

  /// No description provided for @syncedSettingsNote.
  ///
  /// In pl, this message translates to:
  /// **'Wygląd, dostępność, język i wybrany dom zapisują się na Twoim koncie – na każdym urządzeniu są takie same.'**
  String get syncedSettingsNote;

  /// No description provided for @continueWithGoogle.
  ///
  /// In pl, this message translates to:
  /// **'Kontynuuj z Google'**
  String get continueWithGoogle;

  /// No description provided for @orDivider.
  ///
  /// In pl, this message translates to:
  /// **'lub'**
  String get orDivider;

  /// No description provided for @googleUnavailableDemo.
  ///
  /// In pl, this message translates to:
  /// **'Logowanie przez Google, Facebooka i Microsoft działa po podłączeniu serwera kont (Supabase).'**
  String get googleUnavailableDemo;

  /// No description provided for @twoFactorTitle.
  ///
  /// In pl, this message translates to:
  /// **'Logowanie dwuetapowe'**
  String get twoFactorTitle;

  /// No description provided for @twoFactorPrompt.
  ///
  /// In pl, this message translates to:
  /// **'Wpisz 6-cyfrowy kod z aplikacji uwierzytelniającej (np. Google Authenticator).'**
  String get twoFactorPrompt;

  /// No description provided for @twoFactorCode.
  ///
  /// In pl, this message translates to:
  /// **'Kod z aplikacji'**
  String get twoFactorCode;

  /// No description provided for @twoFactorVerify.
  ///
  /// In pl, this message translates to:
  /// **'Potwierdź'**
  String get twoFactorVerify;

  /// No description provided for @twoFactorInvalid.
  ///
  /// In pl, this message translates to:
  /// **'Kod jest nieprawidłowy albo wygasł. Spróbuj z nowym kodem.'**
  String get twoFactorInvalid;

  /// No description provided for @twoFactorCodeFormat.
  ///
  /// In pl, this message translates to:
  /// **'Kod ma 6 cyfr'**
  String get twoFactorCodeFormat;

  /// No description provided for @twoFactorUseOtherAccount.
  ///
  /// In pl, this message translates to:
  /// **'Zaloguj się na inne konto'**
  String get twoFactorUseOtherAccount;

  /// No description provided for @securityTitle.
  ///
  /// In pl, this message translates to:
  /// **'Bezpieczeństwo'**
  String get securityTitle;

  /// No description provided for @twoFactorOn.
  ///
  /// In pl, this message translates to:
  /// **'Włączone – przy logowaniu poprosimy o kod z aplikacji.'**
  String get twoFactorOn;

  /// No description provided for @twoFactorOff.
  ///
  /// In pl, this message translates to:
  /// **'Wyłączone – do logowania wystarczy hasło lub konto Google.'**
  String get twoFactorOff;

  /// No description provided for @twoFactorEnable.
  ///
  /// In pl, this message translates to:
  /// **'Włącz'**
  String get twoFactorEnable;

  /// No description provided for @twoFactorDisable.
  ///
  /// In pl, this message translates to:
  /// **'Wyłącz'**
  String get twoFactorDisable;

  /// No description provided for @twoFactorStep1.
  ///
  /// In pl, this message translates to:
  /// **'Zainstaluj aplikację uwierzytelniającą, np. Google Authenticator lub Microsoft Authenticator.'**
  String get twoFactorStep1;

  /// No description provided for @twoFactorStep2.
  ///
  /// In pl, this message translates to:
  /// **'Zeskanuj kod QR w aplikacji albo wpisz klucz ręcznie.'**
  String get twoFactorStep2;

  /// No description provided for @twoFactorStep3.
  ///
  /// In pl, this message translates to:
  /// **'Wpisz 6-cyfrowy kod, który pokaże aplikacja.'**
  String get twoFactorStep3;

  /// No description provided for @twoFactorSecret.
  ///
  /// In pl, this message translates to:
  /// **'Klucz'**
  String get twoFactorSecret;

  /// No description provided for @twoFactorCopy.
  ///
  /// In pl, this message translates to:
  /// **'Kopiuj klucz'**
  String get twoFactorCopy;

  /// No description provided for @twoFactorCopied.
  ///
  /// In pl, this message translates to:
  /// **'Skopiowano klucz'**
  String get twoFactorCopied;

  /// No description provided for @twoFactorOpenApp.
  ///
  /// In pl, this message translates to:
  /// **'Otwórz w aplikacji'**
  String get twoFactorOpenApp;

  /// No description provided for @twoFactorEnabledMsg.
  ///
  /// In pl, this message translates to:
  /// **'Logowanie dwuetapowe jest włączone'**
  String get twoFactorEnabledMsg;

  /// No description provided for @twoFactorDisabledMsg.
  ///
  /// In pl, this message translates to:
  /// **'Logowanie dwuetapowe zostało wyłączone'**
  String get twoFactorDisabledMsg;

  /// No description provided for @twoFactorDisableConfirm.
  ///
  /// In pl, this message translates to:
  /// **'Wyłączyć logowanie dwuetapowe? Do zalogowania wystarczy wtedy samo hasło.'**
  String get twoFactorDisableConfirm;

  /// No description provided for @twoFactorDemo.
  ///
  /// In pl, this message translates to:
  /// **'Dostępne po podłączeniu serwera kont (Supabase).'**
  String get twoFactorDemo;

  /// No description provided for @twoFactorDisableNeedsCode.
  ///
  /// In pl, this message translates to:
  /// **'Aby potwierdzić, że to Ty, wpisz aktualny kod z aplikacji uwierzytelniającej.'**
  String get twoFactorDisableNeedsCode;

  /// No description provided for @setPassword.
  ///
  /// In pl, this message translates to:
  /// **'Ustaw hasło'**
  String get setPassword;

  /// No description provided for @noPasswordYet.
  ///
  /// In pl, this message translates to:
  /// **'Brak – logujesz się przez Google, Facebooka lub Microsoft'**
  String get noPasswordYet;

  /// No description provided for @setPasswordIntro.
  ///
  /// In pl, this message translates to:
  /// **'Ustaw hasło, aby logować się także e-mailem. Dla bezpieczeństwa wyślemy kod na adres e-mail Twojego konta.'**
  String get setPasswordIntro;

  /// No description provided for @sendEmailCode.
  ///
  /// In pl, this message translates to:
  /// **'Wyślij kod'**
  String get sendEmailCode;

  /// No description provided for @emailCodeSent.
  ///
  /// In pl, this message translates to:
  /// **'Wysłaliśmy kod na adres e-mail Twojego konta. Wpisz go poniżej razem z nowym hasłem.'**
  String get emailCodeSent;

  /// No description provided for @emailCode.
  ///
  /// In pl, this message translates to:
  /// **'Kod z e-maila'**
  String get emailCode;

  /// No description provided for @wrongEmailCode.
  ///
  /// In pl, this message translates to:
  /// **'Kod z e-maila jest nieprawidłowy albo wygasł'**
  String get wrongEmailCode;

  /// No description provided for @navHistory.
  ///
  /// In pl, this message translates to:
  /// **'Historia'**
  String get navHistory;

  /// No description provided for @historySubtitle.
  ///
  /// In pl, this message translates to:
  /// **'Kto, co i kiedy – ostatnie 7 dni.'**
  String get historySubtitle;

  /// No description provided for @historyFilterActions.
  ///
  /// In pl, this message translates to:
  /// **'Akcje'**
  String get historyFilterActions;

  /// No description provided for @historyFilterStates.
  ///
  /// In pl, this message translates to:
  /// **'Stany'**
  String get historyFilterStates;

  /// No description provided for @historyFilterChanges.
  ///
  /// In pl, this message translates to:
  /// **'Zmiany'**
  String get historyFilterChanges;

  /// No description provided for @historyEmpty.
  ///
  /// In pl, this message translates to:
  /// **'Brak wpisów z ostatnich 7 dni.'**
  String get historyEmpty;

  /// No description provided for @historyToday.
  ///
  /// In pl, this message translates to:
  /// **'Dziś'**
  String get historyToday;

  /// No description provided for @historyYesterday.
  ///
  /// In pl, this message translates to:
  /// **'Wczoraj'**
  String get historyYesterday;

  /// No description provided for @historySystem.
  ///
  /// In pl, this message translates to:
  /// **'Urządzenie'**
  String get historySystem;

  /// No description provided for @historySomeone.
  ///
  /// In pl, this message translates to:
  /// **'Ktoś'**
  String get historySomeone;

  /// No description provided for @historyAssistant.
  ///
  /// In pl, this message translates to:
  /// **'przez asystenta'**
  String get historyAssistant;

  /// No description provided for @historyOnline.
  ///
  /// In pl, this message translates to:
  /// **'Połączenie wróciło'**
  String get historyOnline;

  /// No description provided for @historyOffline.
  ///
  /// In pl, this message translates to:
  /// **'Utracono połączenie'**
  String get historyOffline;

  /// No description provided for @historyNoRoom.
  ///
  /// In pl, this message translates to:
  /// **'bez pokoju'**
  String get historyNoRoom;

  /// No description provided for @historySceneRun.
  ///
  /// In pl, this message translates to:
  /// **'Uruchomiono scenę „{name}”'**
  String historySceneRun(String name);

  /// No description provided for @historyRoomCreated.
  ///
  /// In pl, this message translates to:
  /// **'Dodano pokój „{name}”'**
  String historyRoomCreated(String name);

  /// No description provided for @historyRoomRenamed.
  ///
  /// In pl, this message translates to:
  /// **'Zmieniono nazwę pokoju „{from}” na „{to}”'**
  String historyRoomRenamed(String from, String to);

  /// No description provided for @historyRoomDeleted.
  ///
  /// In pl, this message translates to:
  /// **'Usunięto pokój „{name}”'**
  String historyRoomDeleted(String name);

  /// No description provided for @historySceneCreated.
  ///
  /// In pl, this message translates to:
  /// **'Dodano scenę „{name}”'**
  String historySceneCreated(String name);

  /// No description provided for @historySceneUpdated.
  ///
  /// In pl, this message translates to:
  /// **'Zmieniono scenę „{name}”'**
  String historySceneUpdated(String name);

  /// No description provided for @historySceneDeleted.
  ///
  /// In pl, this message translates to:
  /// **'Usunięto scenę „{name}”'**
  String historySceneDeleted(String name);

  /// No description provided for @historyDeviceRenamed.
  ///
  /// In pl, this message translates to:
  /// **'Zmieniono nazwę „{from}” na „{to}”'**
  String historyDeviceRenamed(String from, String to);

  /// No description provided for @historyDeviceMoved.
  ///
  /// In pl, this message translates to:
  /// **'{device} → {room}'**
  String historyDeviceMoved(String device, String room);

  /// No description provided for @historyMemberJoined.
  ///
  /// In pl, this message translates to:
  /// **'{name} dołącza do domu'**
  String historyMemberJoined(String name);

  /// No description provided for @historyMemberRemoved.
  ///
  /// In pl, this message translates to:
  /// **'Usunięto z domu: {name}'**
  String historyMemberRemoved(String name);

  /// No description provided for @historyMemberRole.
  ///
  /// In pl, this message translates to:
  /// **'{name}: nowa rola – {role}'**
  String historyMemberRole(String name, String role);

  /// No description provided for @historyInviteCreated.
  ///
  /// In pl, this message translates to:
  /// **'Utworzono zaproszenie ({role})'**
  String historyInviteCreated(String role);

  /// No description provided for @historyHomeRenamed.
  ///
  /// In pl, this message translates to:
  /// **'Zmieniono nazwę domu na „{to}”'**
  String historyHomeRenamed(String to);

  /// No description provided for @historyIntegrationConnected.
  ///
  /// In pl, this message translates to:
  /// **'Połączono {provider}'**
  String historyIntegrationConnected(String provider);

  /// No description provided for @historyIntegrationDisconnected.
  ///
  /// In pl, this message translates to:
  /// **'Odłączono {provider}'**
  String historyIntegrationDisconnected(String provider);

  /// No description provided for @historyShowMore.
  ///
  /// In pl, this message translates to:
  /// **'Pokaż starsze'**
  String get historyShowMore;

  /// No description provided for @emailNotConfirmed.
  ///
  /// In pl, this message translates to:
  /// **'To konto nie jest jeszcze potwierdzone. Kliknij link z e-maila albo wyślij go ponownie.'**
  String get emailNotConfirmed;

  /// No description provided for @resendConfirmation.
  ///
  /// In pl, this message translates to:
  /// **'Wyślij e-mail ponownie'**
  String get resendConfirmation;

  /// No description provided for @confirmationResent.
  ///
  /// In pl, this message translates to:
  /// **'Wysłaliśmy nowy link. Sprawdź też folder Spam.'**
  String get confirmationResent;

  /// No description provided for @emailRateLimited.
  ///
  /// In pl, this message translates to:
  /// **'Wysłano już kilka maili – spróbuj ponownie za kilka minut.'**
  String get emailRateLimited;

  /// No description provided for @noticeNow.
  ///
  /// In pl, this message translates to:
  /// **'teraz'**
  String get noticeNow;

  /// No description provided for @noticeMemberJoined.
  ///
  /// In pl, this message translates to:
  /// **'dołączył(a) do domu'**
  String get noticeMemberJoined;

  /// No description provided for @noticeYouJoined.
  ///
  /// In pl, this message translates to:
  /// **'Dołączyłeś(-aś) do domu „{home}”'**
  String noticeYouJoined(String home);

  /// No description provided for @historyTabUsers.
  ///
  /// In pl, this message translates to:
  /// **'Użytkownicy'**
  String get historyTabUsers;

  /// No description provided for @historyMemberLeft.
  ///
  /// In pl, this message translates to:
  /// **'{name} opuszcza dom'**
  String historyMemberLeft(String name);

  /// No description provided for @noticeMemberLeft.
  ///
  /// In pl, this message translates to:
  /// **'opuścił(a) dom'**
  String get noticeMemberLeft;

  /// No description provided for @noticeMemberRemoved.
  ///
  /// In pl, this message translates to:
  /// **'usunął(-ęła) z domu: {name}'**
  String noticeMemberRemoved(String name);

  /// No description provided for @noticeRoleChanged.
  ///
  /// In pl, this message translates to:
  /// **'zmienił(a) rolę: {name} – {role}'**
  String noticeRoleChanged(String name, String role);

  /// No description provided for @noticeYourRole.
  ///
  /// In pl, this message translates to:
  /// **'zmienił(a) Twoją rolę na: {role}'**
  String noticeYourRole(String role);

  /// No description provided for @noticeYouLeft.
  ///
  /// In pl, this message translates to:
  /// **'Opuściłeś(-aś) dom „{home}”'**
  String noticeYouLeft(String home);

  /// No description provided for @noticeYouWereRemoved.
  ///
  /// In pl, this message translates to:
  /// **'Usunięto Cię z domu „{home}”'**
  String noticeYouWereRemoved(String home);

  /// No description provided for @noticeYouRemoved.
  ///
  /// In pl, this message translates to:
  /// **'usunąłeś(-aś) z domu: {name}'**
  String noticeYouRemoved(String name);

  /// No description provided for @noticeYouChangedRole.
  ///
  /// In pl, this message translates to:
  /// **'zmieniłeś(-aś) rolę: {name} – {role}'**
  String noticeYouChangedRole(String name, String role);

  /// No description provided for @noticeHomeRenamed.
  ///
  /// In pl, this message translates to:
  /// **'zmienił(a) nazwę domu na „{home}”'**
  String noticeHomeRenamed(String home);

  /// No description provided for @noticeYouRenamedHome.
  ///
  /// In pl, this message translates to:
  /// **'zmieniłeś(-aś) nazwę domu na „{home}”'**
  String noticeYouRenamedHome(String home);

  /// No description provided for @termsTitle.
  ///
  /// In pl, this message translates to:
  /// **'Regulamin'**
  String get termsTitle;

  /// No description provided for @termsAcceptPrefix.
  ///
  /// In pl, this message translates to:
  /// **'Korzystając z aplikacji, akceptujesz'**
  String get termsAcceptPrefix;

  /// Notka na stronie regulaminu, gdy język nie ma własnego tłumaczenia (pusta dla pl/en).
  ///
  /// In pl, this message translates to:
  /// **''**
  String get termsOnlyInEnglish;

  /// No description provided for @trademarkNotice.
  ///
  /// In pl, this message translates to:
  /// **'Sviniarski Systems łączy się z SUPLA i eWeLink wyłącznie przez ich oficjalne API, po Twojej autoryzacji. SUPLA, eWeLink i inne znaki należą do ich właścicieli; aplikacja nie jest z nimi powiązana.'**
  String get trademarkNotice;

  /// No description provided for @openSourceLicenses.
  ///
  /// In pl, this message translates to:
  /// **'Licencje open source'**
  String get openSourceLicenses;

  /// No description provided for @privacyTitle.
  ///
  /// In pl, this message translates to:
  /// **'Polityka prywatności'**
  String get privacyTitle;

  /// No description provided for @continueWithFacebook.
  ///
  /// In pl, this message translates to:
  /// **'Kontynuuj z Facebookiem'**
  String get continueWithFacebook;

  /// No description provided for @continueWithMicrosoft.
  ///
  /// In pl, this message translates to:
  /// **'Kontynuuj z Microsoft'**
  String get continueWithMicrosoft;

  /// No description provided for @socialNoEmail.
  ///
  /// In pl, this message translates to:
  /// **'Ta platforma nie udostępniła adresu e-mail, a konto w aplikacji jest przypisane do e-maila. Zaloguj się inną metodą albo dodaj e-mail w ustawieniach tej platformy.'**
  String get socialNoEmail;

  /// No description provided for @checkingAccount.
  ///
  /// In pl, this message translates to:
  /// **'Sprawdzanie konta…'**
  String get checkingAccount;

  /// No description provided for @linkTitle.
  ///
  /// In pl, this message translates to:
  /// **'Połącz logowanie przez {provider}'**
  String linkTitle(String provider);

  /// No description provided for @linkPrompt.
  ///
  /// In pl, this message translates to:
  /// **'Konto {email} już istnieje. Aby od teraz logować się do niego przez {provider}, podaj raz hasło do tego konta.'**
  String linkPrompt(String email, String provider);

  /// No description provided for @linkConfirm.
  ///
  /// In pl, this message translates to:
  /// **'Połącz i zaloguj'**
  String get linkConfirm;

  /// No description provided for @linkWrongPassword.
  ///
  /// In pl, this message translates to:
  /// **'Nieprawidłowe hasło.'**
  String get linkWrongPassword;

  /// No description provided for @linkTooManyAttempts.
  ///
  /// In pl, this message translates to:
  /// **'Zbyt wiele prób. Spróbuj ponownie za 15 minut.'**
  String get linkTooManyAttempts;

  /// No description provided for @createPasswordTitle.
  ///
  /// In pl, this message translates to:
  /// **'Ustaw hasło do konta'**
  String get createPasswordTitle;

  /// No description provided for @createPasswordPrompt.
  ///
  /// In pl, this message translates to:
  /// **'Konto {email} jest gotowe. Ustaw hasło — zalogujesz się nim także e-mailem, a przy łączeniu kolejnych platform potwierdzisz, że to Ty.'**
  String createPasswordPrompt(String email);

  /// No description provided for @createPasswordSave.
  ///
  /// In pl, this message translates to:
  /// **'Zapisz hasło i przejdź dalej'**
  String get createPasswordSave;

  /// No description provided for @signInMethods.
  ///
  /// In pl, this message translates to:
  /// **'Sposoby logowania'**
  String get signInMethods;

  /// No description provided for @navAdvanced.
  ///
  /// In pl, this message translates to:
  /// **'Zaawansowane'**
  String get navAdvanced;

  /// No description provided for @navRules.
  ///
  /// In pl, this message translates to:
  /// **'Automatyzacje'**
  String get navRules;

  /// No description provided for @more.
  ///
  /// In pl, this message translates to:
  /// **'Więcej'**
  String get more;

  /// No description provided for @edit.
  ///
  /// In pl, this message translates to:
  /// **'Edytuj'**
  String get edit;

  /// No description provided for @deviceRemoved.
  ///
  /// In pl, this message translates to:
  /// **'usunięte urządzenie'**
  String get deviceRemoved;

  /// No description provided for @forgotPassword.
  ///
  /// In pl, this message translates to:
  /// **'Nie pamiętasz hasła?'**
  String get forgotPassword;

  /// No description provided for @resetPasswordDialogBody.
  ///
  /// In pl, this message translates to:
  /// **'Podaj adres e-mail konta — wyślemy link do ustawienia nowego hasła.'**
  String get resetPasswordDialogBody;

  /// No description provided for @resetPasswordSend.
  ///
  /// In pl, this message translates to:
  /// **'Wyślij link'**
  String get resetPasswordSend;

  /// No description provided for @resetLinkSent.
  ///
  /// In pl, this message translates to:
  /// **'Jeśli konto z tym adresem istnieje, wysłaliśmy na niego link do ustawienia nowego hasła.'**
  String get resetLinkSent;

  /// No description provided for @resetPasswordTitle.
  ///
  /// In pl, this message translates to:
  /// **'Ustaw nowe hasło'**
  String get resetPasswordTitle;

  /// No description provided for @resetPasswordPrompt.
  ///
  /// In pl, this message translates to:
  /// **'Wpisz nowe hasło do konta {email}.'**
  String resetPasswordPrompt(String email);

  /// No description provided for @resetPasswordSave.
  ///
  /// In pl, this message translates to:
  /// **'Zapisz nowe hasło'**
  String get resetPasswordSave;

  /// No description provided for @resetSamePassword.
  ///
  /// In pl, this message translates to:
  /// **'Nowe hasło musi być inne niż poprzednie.'**
  String get resetSamePassword;

  /// No description provided for @trigTurnsOn.
  ///
  /// In pl, this message translates to:
  /// **'włączy się'**
  String get trigTurnsOn;

  /// No description provided for @trigTurnsOff.
  ///
  /// In pl, this message translates to:
  /// **'wyłączy się'**
  String get trigTurnsOff;

  /// No description provided for @trigOpens.
  ///
  /// In pl, this message translates to:
  /// **'otworzy się'**
  String get trigOpens;

  /// No description provided for @trigCloses.
  ///
  /// In pl, this message translates to:
  /// **'zamknie się'**
  String get trigCloses;

  /// No description provided for @trigDetects.
  ///
  /// In pl, this message translates to:
  /// **'wykryje (np. ruch)'**
  String get trigDetects;

  /// No description provided for @trigClears.
  ///
  /// In pl, this message translates to:
  /// **'przestanie wykrywać'**
  String get trigClears;

  /// No description provided for @trigAbove.
  ///
  /// In pl, this message translates to:
  /// **'przekroczy'**
  String get trigAbove;

  /// No description provided for @trigBelow.
  ///
  /// In pl, this message translates to:
  /// **'spadnie poniżej'**
  String get trigBelow;

  /// No description provided for @everyDay.
  ///
  /// In pl, this message translates to:
  /// **'Codziennie'**
  String get everyDay;

  /// No description provided for @whenDevice.
  ///
  /// In pl, this message translates to:
  /// **'Gdy {device} {what}'**
  String whenDevice(String device, String what);

  /// No description provided for @automationsSubtitle.
  ///
  /// In pl, this message translates to:
  /// **'Reguły „jeśli → to” dla wszystkich urządzeń: o określonej porze albo gdy coś się zmieni w domu.'**
  String get automationsSubtitle;

  /// No description provided for @newAutomation.
  ///
  /// In pl, this message translates to:
  /// **'Nowa automatyzacja'**
  String get newAutomation;

  /// No description provided for @editAutomation.
  ///
  /// In pl, this message translates to:
  /// **'Edytuj automatyzację'**
  String get editAutomation;

  /// No description provided for @automationsEmptyTitle.
  ///
  /// In pl, this message translates to:
  /// **'Brak automatyzacji'**
  String get automationsEmptyTitle;

  /// No description provided for @automationsEmptyBody.
  ///
  /// In pl, this message translates to:
  /// **'Na przykład: o 22:00 zamknij rolety albo gdy brama się otworzy, zapal światło na podjeździe.'**
  String get automationsEmptyBody;

  /// No description provided for @onlyBetween.
  ///
  /// In pl, this message translates to:
  /// **'Tylko {from}–{to}'**
  String onlyBetween(String from, String to);

  /// No description provided for @lastRun.
  ///
  /// In pl, this message translates to:
  /// **'Ostatnio: {time}'**
  String lastRun(String time);

  /// No description provided for @automationsCloudNote.
  ///
  /// In pl, this message translates to:
  /// **'Automatyzacje działają w chmurze — także gdy aplikacja jest zamknięta. Każde uruchomienie widać w Historii.'**
  String get automationsCloudNote;

  /// No description provided for @deleteAutomationTitle.
  ///
  /// In pl, this message translates to:
  /// **'Usunąć automatyzację?'**
  String get deleteAutomationTitle;

  /// No description provided for @deleteAutomationBody.
  ///
  /// In pl, this message translates to:
  /// **'Automatyzacja „{name}” przestanie działać.'**
  String deleteAutomationBody(String name);

  /// No description provided for @automationNeedsValue.
  ///
  /// In pl, this message translates to:
  /// **'Podaj wartość progu.'**
  String get automationNeedsValue;

  /// No description provided for @automationNeedsTrigger.
  ///
  /// In pl, this message translates to:
  /// **'Wybierz, kiedy automatyzacja ma się uruchomić.'**
  String get automationNeedsTrigger;

  /// No description provided for @automationNeedsAction.
  ///
  /// In pl, this message translates to:
  /// **'Wybierz przynajmniej jedną akcję.'**
  String get automationNeedsAction;

  /// No description provided for @automationName.
  ///
  /// In pl, this message translates to:
  /// **'Nazwa automatyzacji'**
  String get automationName;

  /// No description provided for @automationEnabled.
  ///
  /// In pl, this message translates to:
  /// **'Włączona'**
  String get automationEnabled;

  /// No description provided for @automationWhen.
  ///
  /// In pl, this message translates to:
  /// **'Kiedy'**
  String get automationWhen;

  /// No description provided for @triggerSchedule.
  ///
  /// In pl, this message translates to:
  /// **'O godzinie'**
  String get triggerSchedule;

  /// No description provided for @triggerDevice.
  ///
  /// In pl, this message translates to:
  /// **'Gdy urządzenie'**
  String get triggerDevice;

  /// No description provided for @atTime.
  ///
  /// In pl, this message translates to:
  /// **'Godzina'**
  String get atTime;

  /// No description provided for @everyDayHint.
  ///
  /// In pl, this message translates to:
  /// **'Bez zaznaczonych dni = codziennie.'**
  String get everyDayHint;

  /// No description provided for @noWatchableDevices.
  ///
  /// In pl, this message translates to:
  /// **'Brak urządzeń, których stan można obserwować.'**
  String get noWatchableDevices;

  /// No description provided for @thresholdValue.
  ///
  /// In pl, this message translates to:
  /// **'Wartość'**
  String get thresholdValue;

  /// No description provided for @automationCondition.
  ///
  /// In pl, this message translates to:
  /// **'Warunek'**
  String get automationCondition;

  /// No description provided for @automationConditionHint.
  ///
  /// In pl, this message translates to:
  /// **'Opcjonalnie — np. światło z czujnika ruchu tylko wieczorem.'**
  String get automationConditionHint;

  /// No description provided for @onlyBetweenToggle.
  ///
  /// In pl, this message translates to:
  /// **'Tylko w określonych godzinach'**
  String get onlyBetweenToggle;

  /// No description provided for @fromTime.
  ///
  /// In pl, this message translates to:
  /// **'Od'**
  String get fromTime;

  /// No description provided for @toTime.
  ///
  /// In pl, this message translates to:
  /// **'Do'**
  String get toTime;

  /// No description provided for @automationDo.
  ///
  /// In pl, this message translates to:
  /// **'Co zrobić'**
  String get automationDo;

  /// No description provided for @runScenes.
  ///
  /// In pl, this message translates to:
  /// **'Uruchom sceny'**
  String get runScenes;

  /// No description provided for @controlDevices.
  ///
  /// In pl, this message translates to:
  /// **'Steruj urządzeniami'**
  String get controlDevices;

  /// No description provided for @historyAutomationRun.
  ///
  /// In pl, this message translates to:
  /// **'Automatyzacja „{name}” uruchomiona'**
  String historyAutomationRun(String name);

  /// No description provided for @historyAutomationPartial.
  ///
  /// In pl, this message translates to:
  /// **'Automatyzacja „{name}”: {failed} akcji się nie udało'**
  String historyAutomationPartial(String name, int failed);

  /// No description provided for @deleteAccountTitle.
  ///
  /// In pl, this message translates to:
  /// **'Usuń konto'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccount.
  ///
  /// In pl, this message translates to:
  /// **'Usuń konto…'**
  String get deleteAccount;

  /// No description provided for @deleteAccountInfo.
  ///
  /// In pl, this message translates to:
  /// **'Usuwa konto, profil i zdjęcie. Domy, w których jesteś sam, znikną razem z urządzeniami i historią; dom z innymi domownikami przejdzie na jednego z nich.'**
  String get deleteAccountInfo;

  /// No description provided for @deleteAccountWarning.
  ///
  /// In pl, this message translates to:
  /// **'Tej operacji nie można cofnąć. Połączenia z SUPLA i eWeLink w Twoich domach zostaną usunięte razem z nimi.'**
  String get deleteAccountWarning;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In pl, this message translates to:
  /// **'Rozumiem — chcę usunąć konto na zawsze'**
  String get deleteAccountConfirm;

  /// No description provided for @deleteAccountForever.
  ///
  /// In pl, this message translates to:
  /// **'Usuń na zawsze'**
  String get deleteAccountForever;

  /// No description provided for @termsUpdatedTitle.
  ///
  /// In pl, this message translates to:
  /// **'Zaktualizowaliśmy regulamin'**
  String get termsUpdatedTitle;

  /// No description provided for @termsUpdatedBody.
  ///
  /// In pl, this message translates to:
  /// **'Od {date} obowiązuje nowa wersja regulaminu. Co się zmieniło:'**
  String termsUpdatedBody(String date);

  /// No description provided for @termsAccept.
  ///
  /// In pl, this message translates to:
  /// **'Akceptuję'**
  String get termsAccept;

  /// No description provided for @voiceListening.
  ///
  /// In pl, this message translates to:
  /// **'Słucham…'**
  String get voiceListening;

  /// No description provided for @voiceSpeak.
  ///
  /// In pl, this message translates to:
  /// **'Powiedz polecenie'**
  String get voiceSpeak;

  /// No description provided for @voiceStop.
  ///
  /// In pl, this message translates to:
  /// **'Przestań słuchać'**
  String get voiceStop;

  /// No description provided for @voiceRepliesOn.
  ///
  /// In pl, this message translates to:
  /// **'Czytaj odpowiedzi na głos'**
  String get voiceRepliesOn;

  /// No description provided for @voiceRepliesOff.
  ///
  /// In pl, this message translates to:
  /// **'Nie czytaj odpowiedzi'**
  String get voiceRepliesOff;

  /// No description provided for @historyAutomationCreated.
  ///
  /// In pl, this message translates to:
  /// **'Utworzono automatyzację „{name}”'**
  String historyAutomationCreated(String name);

  /// No description provided for @historyAutomationUpdated.
  ///
  /// In pl, this message translates to:
  /// **'Zmieniono automatyzację „{name}”'**
  String historyAutomationUpdated(String name);

  /// No description provided for @historyAutomationDeleted.
  ///
  /// In pl, this message translates to:
  /// **'Usunięto automatyzację „{name}”'**
  String historyAutomationDeleted(String name);

  /// No description provided for @historyAutomationEnabled.
  ///
  /// In pl, this message translates to:
  /// **'Włączono automatyzację „{name}”'**
  String historyAutomationEnabled(String name);

  /// No description provided for @historyAutomationDisabled.
  ///
  /// In pl, this message translates to:
  /// **'Wyłączono automatyzację „{name}”'**
  String historyAutomationDisabled(String name);

  /// No description provided for @integrationImouDesc.
  ///
  /// In pl, this message translates to:
  /// **'Kamery i rejestratory Imou: podgląd na żywo i zdjęcie na kafelku bramy czy garażu.'**
  String get integrationImouDesc;

  /// No description provided for @integrationHikvisionDesc.
  ///
  /// In pl, this message translates to:
  /// **'Kamery i rejestratory Hikvision (Hik-Connect): podgląd na żywo i zdjęcie przy sterowaniu bramą.'**
  String get integrationHikvisionDesc;

  /// No description provided for @cameraOffline.
  ///
  /// In pl, this message translates to:
  /// **'Kamera jest offline.'**
  String get cameraOffline;

  /// No description provided for @cameraNoImage.
  ///
  /// In pl, this message translates to:
  /// **'Nie udało się pobrać obrazu.'**
  String get cameraNoImage;

  /// No description provided for @cameraImage.
  ///
  /// In pl, this message translates to:
  /// **'Obraz z kamery'**
  String get cameraImage;

  /// No description provided for @cameraLive.
  ///
  /// In pl, this message translates to:
  /// **'NA ŻYWO'**
  String get cameraLive;

  /// No description provided for @chartPickDate.
  ///
  /// In pl, this message translates to:
  /// **'Wybierz dzień'**
  String get chartPickDate;

  /// No description provided for @chartUntil.
  ///
  /// In pl, this message translates to:
  /// **'Do {date}'**
  String chartUntil(String date);

  /// No description provided for @chartBackToNow.
  ///
  /// In pl, this message translates to:
  /// **'Wróć do teraz'**
  String get chartBackToNow;

  /// No description provided for @chartZoomIn.
  ///
  /// In pl, this message translates to:
  /// **'Przybliż (Ctrl + kółko myszy)'**
  String get chartZoomIn;

  /// No description provided for @chartZoomOut.
  ///
  /// In pl, this message translates to:
  /// **'Oddal'**
  String get chartZoomOut;

  /// No description provided for @chartZoomReset.
  ///
  /// In pl, this message translates to:
  /// **'Cały zakres'**
  String get chartZoomReset;

  /// No description provided for @chartPanLeft.
  ///
  /// In pl, this message translates to:
  /// **'Wcześniej'**
  String get chartPanLeft;

  /// No description provided for @chartPanRight.
  ///
  /// In pl, this message translates to:
  /// **'Później'**
  String get chartPanRight;

  /// No description provided for @layoutEdit.
  ///
  /// In pl, this message translates to:
  /// **'Edytuj układ'**
  String get layoutEdit;

  /// No description provided for @layoutDone.
  ///
  /// In pl, this message translates to:
  /// **'Gotowe'**
  String get layoutDone;

  /// No description provided for @layoutReset.
  ///
  /// In pl, this message translates to:
  /// **'Przywróć domyślny'**
  String get layoutReset;

  /// No description provided for @layoutResize.
  ///
  /// In pl, this message translates to:
  /// **'Zmień rozmiar kafelka'**
  String get layoutResize;

  /// No description provided for @layoutHint.
  ///
  /// In pl, this message translates to:
  /// **'Przeciągnij kafelek na miejsce innego, aby zmienić kolejność. Wszystkie kafelki mają ten sam rozmiar. Układ zapisuje się na Twoim koncie.'**
  String get layoutHint;

  /// No description provided for @liveClosed.
  ///
  /// In pl, this message translates to:
  /// **'Zamknięte'**
  String get liveClosed;

  /// No description provided for @liveOpen.
  ///
  /// In pl, this message translates to:
  /// **'Otwarte'**
  String get liveOpen;

  /// No description provided for @liveOpening.
  ///
  /// In pl, this message translates to:
  /// **'Otwiera się…'**
  String get liveOpening;

  /// No description provided for @liveClosing.
  ///
  /// In pl, this message translates to:
  /// **'Zamyka się…'**
  String get liveClosing;

  /// No description provided for @liveStopped.
  ///
  /// In pl, this message translates to:
  /// **'Zatrzymane · otwarte {p}%'**
  String liveStopped(int p);

  /// No description provided for @liveUnknown.
  ///
  /// In pl, this message translates to:
  /// **'Stan nieznany'**
  String get liveUnknown;

  /// No description provided for @liveShutterClosed.
  ///
  /// In pl, this message translates to:
  /// **'Zasłonięte'**
  String get liveShutterClosed;

  /// No description provided for @liveShutterOpen.
  ///
  /// In pl, this message translates to:
  /// **'Odsłonięte'**
  String get liveShutterOpen;

  /// No description provided for @liveShutterPartial.
  ///
  /// In pl, this message translates to:
  /// **'Zasłonięte w {p}%'**
  String liveShutterPartial(int p);

  /// No description provided for @liveShutterUp.
  ///
  /// In pl, this message translates to:
  /// **'Odsłania się…'**
  String get liveShutterUp;

  /// No description provided for @liveShutterDown.
  ///
  /// In pl, this message translates to:
  /// **'Zasłania się…'**
  String get liveShutterDown;

  /// No description provided for @liveNextUp.
  ///
  /// In pl, this message translates to:
  /// **'↑ w górę'**
  String get liveNextUp;

  /// No description provided for @liveNextDown.
  ///
  /// In pl, this message translates to:
  /// **'↓ w dół'**
  String get liveNextDown;

  /// No description provided for @liveNextStop.
  ///
  /// In pl, this message translates to:
  /// **'■ stop'**
  String get liveNextStop;

  /// No description provided for @travelTitle.
  ///
  /// In pl, this message translates to:
  /// **'Czas otwierania'**
  String get travelTitle;

  /// No description provided for @travelHint.
  ///
  /// In pl, this message translates to:
  /// **'Ile trwa pełne otwarcie. Z tego kafelek liczy, jak daleko jest brama w trakcie ruchu (czujnik podaje tylko otwarte / zamknięte).'**
  String get travelHint;

  /// No description provided for @travelSeconds.
  ///
  /// In pl, this message translates to:
  /// **'{s} s'**
  String travelSeconds(int s);

  /// No description provided for @cameraWatchLive.
  ///
  /// In pl, this message translates to:
  /// **'Oglądaj na żywo'**
  String get cameraWatchLive;

  /// No description provided for @cameraRefresh.
  ///
  /// In pl, this message translates to:
  /// **'Odśwież obraz'**
  String get cameraRefresh;

  /// No description provided for @cameraShow.
  ///
  /// In pl, this message translates to:
  /// **'Pokaż obraz z kamery'**
  String get cameraShow;

  /// No description provided for @previewCamera.
  ///
  /// In pl, this message translates to:
  /// **'Kamera podglądu'**
  String get previewCamera;

  /// No description provided for @previewCameraHint.
  ///
  /// In pl, this message translates to:
  /// **'Po poleceniu (np. otwórz bramę) na kafelku przez 30 s widać obraz z tej kamery.'**
  String get previewCameraHint;

  /// No description provided for @previewCameraNone.
  ///
  /// In pl, this message translates to:
  /// **'Bez kamery'**
  String get previewCameraNone;

  /// No description provided for @imouNotConfigured.
  ///
  /// In pl, this message translates to:
  /// **'Konto Imou nie jest skonfigurowane w Hubie.'**
  String get imouNotConfigured;

  /// No description provided for @camerasAssigned.
  ///
  /// In pl, this message translates to:
  /// **'Przypisano kamery: {count}'**
  String camerasAssigned(int count);

  /// No description provided for @assignCamerasTitle.
  ///
  /// In pl, this message translates to:
  /// **'Kamery w tym domu'**
  String get assignCamerasTitle;

  /// No description provided for @assignCamerasHint.
  ///
  /// In pl, this message translates to:
  /// **'Zaznacz kamery z Twojego konta instalatora, które mają być widoczne dla domowników.'**
  String get assignCamerasHint;

  /// No description provided for @noInstallerCameras.
  ///
  /// In pl, this message translates to:
  /// **'Na koncie instalatora nie ma kamer. Dodaj je w aplikacji producenta (np. Imou Life).'**
  String get noInstallerCameras;

  /// No description provided for @assignCameras.
  ///
  /// In pl, this message translates to:
  /// **'Przypisz kamery'**
  String get assignCameras;

  /// No description provided for @changeCameras.
  ///
  /// In pl, this message translates to:
  /// **'Zmień kamery'**
  String get changeCameras;

  /// No description provided for @camerasByInstaller.
  ///
  /// In pl, this message translates to:
  /// **'Kamery podłącza instalator Sviniarski.'**
  String get camerasByInstaller;

  /// No description provided for @connectImouAccount.
  ///
  /// In pl, this message translates to:
  /// **'Połącz konto Imou'**
  String get connectImouAccount;

  /// No description provided for @imouLoginUnavailable.
  ///
  /// In pl, this message translates to:
  /// **'Logowanie kontem Imou jeszcze nie jest włączone.'**
  String get imouLoginUnavailable;

  /// No description provided for @imouConnectTitle.
  ///
  /// In pl, this message translates to:
  /// **'Konto Imou'**
  String get imouConnectTitle;

  /// No description provided for @imouConnectedResult.
  ///
  /// In pl, this message translates to:
  /// **'Połączono. Kamery: {count}. {snapshot}'**
  String imouConnectedResult(int count, String snapshot);

  /// No description provided for @imouSnapshotOk.
  ///
  /// In pl, this message translates to:
  /// **'Obraz z kamer działa.'**
  String get imouSnapshotOk;

  /// No description provided for @imouSnapshotFailed.
  ///
  /// In pl, this message translates to:
  /// **'Imou nie udostępnia obrazu dla tego połączenia (kod {code}).'**
  String imouSnapshotFailed(String code);

  /// No description provided for @imouConnectedNoList.
  ///
  /// In pl, this message translates to:
  /// **'Połączono, ale Imou nie pozwoliło pobrać listy kamer (kod {code}).'**
  String imouConnectedNoList(String code);

  /// No description provided for @imouCodeInvalid.
  ///
  /// In pl, this message translates to:
  /// **'Logowanie Imou wygasło albo zostało przerwane. Spróbuj jeszcze raz.'**
  String get imouCodeInvalid;

  /// No description provided for @ok.
  ///
  /// In pl, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @liveStoppedShort.
  ///
  /// In pl, this message translates to:
  /// **'Zatrzymane'**
  String get liveStoppedShort;

  /// No description provided for @tileOpenLabel.
  ///
  /// In pl, this message translates to:
  /// **'otwarcia'**
  String get tileOpenLabel;

  /// No description provided for @tileHistoryActions.
  ///
  /// In pl, this message translates to:
  /// **'Działania'**
  String get tileHistoryActions;

  /// No description provided for @tileHistoryStates.
  ///
  /// In pl, this message translates to:
  /// **'Stany czujnika'**
  String get tileHistoryStates;

  /// No description provided for @tileHistoryEmpty.
  ///
  /// In pl, this message translates to:
  /// **'Brak wpisów z ostatnich 7 dni.'**
  String get tileHistoryEmpty;

  /// No description provided for @tileCameraPreview.
  ///
  /// In pl, this message translates to:
  /// **'Podgląd'**
  String get tileCameraPreview;

  /// No description provided for @travelAuto.
  ///
  /// In pl, this message translates to:
  /// **'Zmierzone automatycznie z czujnika: {s} s (ostatnie przejazdy: {n}).'**
  String travelAuto(int s, int n);

  /// No description provided for @travelSystem.
  ///
  /// In pl, this message translates to:
  /// **'Z ustawień systemu: otwieranie {open} s, zamykanie {close} s.'**
  String travelSystem(int open, int close);

  /// No description provided for @travelDefault.
  ///
  /// In pl, this message translates to:
  /// **'Domyślnie {s} s. Po kilku zamknięciach z czujnikiem aplikacja sama zmierzy czas.'**
  String travelDefault(int s);

  /// No description provided for @travelManual.
  ///
  /// In pl, this message translates to:
  /// **'Ustawione ręcznie.'**
  String get travelManual;

  /// No description provided for @travelUseAuto.
  ///
  /// In pl, this message translates to:
  /// **'Szacuj automatycznie'**
  String get travelUseAuto;

  /// No description provided for @startupTitle.
  ///
  /// In pl, this message translates to:
  /// **'Karta startowa'**
  String get startupTitle;

  /// No description provided for @startupRemember.
  ///
  /// In pl, this message translates to:
  /// **'Otwieraj wybraną kartę przy starcie'**
  String get startupRemember;

  /// No description provided for @startupRememberOn.
  ///
  /// In pl, this message translates to:
  /// **'Po uruchomieniu aplikacja otworzy kartę wybraną poniżej.'**
  String get startupRememberOn;

  /// No description provided for @startupRememberOff.
  ///
  /// In pl, this message translates to:
  /// **'Wyłączone — aplikacja zawsze otwiera Pulpit.'**
  String get startupRememberOff;

  /// No description provided for @startupLast.
  ///
  /// In pl, this message translates to:
  /// **'Ostatnio otwarta karta'**
  String get startupLast;

  /// No description provided for @startupLastHint.
  ///
  /// In pl, this message translates to:
  /// **'Wracasz tam, gdzie skończyłeś.'**
  String get startupLastHint;

  /// No description provided for @startupFavorite.
  ///
  /// In pl, this message translates to:
  /// **'Ulubiona karta'**
  String get startupFavorite;

  /// No description provided for @startupFavoriteHint.
  ///
  /// In pl, this message translates to:
  /// **'Zawsze ta sama karta, niezależnie od tego, gdzie skończyłeś.'**
  String get startupFavoriteHint;

  /// No description provided for @startupFavoriteTab.
  ///
  /// In pl, this message translates to:
  /// **'Ulubiona karta'**
  String get startupFavoriteTab;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en', 'pl', 'uk'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'pl':
      return AppLocalizationsPl();
    case 'uk':
      return AppLocalizationsUk();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
