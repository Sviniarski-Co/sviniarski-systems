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
  /// **'innovations for all generations'**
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
  /// **'Automatyzacje'**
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
  /// **'Podkreślaj linki i przyciski'**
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
  /// **'Cześć! Pomogę Ci znaleźć ustawienie, przejść do ekranu albo połączyć aplikację. Spróbuj: „połącz Supla”, „powiększ tekst”, „wysoki kontrast”.'**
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
  /// **'Jeszcze tego nie rozumiem. Pełny asystent AI pojawi się wkrótce – na razie potrafię nawigować i zmieniać ustawienia dostępności.'**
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

  /// No description provided for @assistantPreview.
  ///
  /// In pl, this message translates to:
  /// **'Wersja podglądowa'**
  String get assistantPreview;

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
