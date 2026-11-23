// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Sviniarski Systems';

  @override
  String get motto => 'innovations for all generations';

  @override
  String get navDashboard => 'Übersicht';

  @override
  String get navRooms => 'Räume';

  @override
  String get navDevices => 'Geräte';

  @override
  String get navAutomations => 'Automationen';

  @override
  String get navIntegrations => 'Integrationen';

  @override
  String get navSettings => 'Einstellungen';

  @override
  String get navMenu => 'Menü';

  @override
  String get a11yTitle => 'Barrierefreiheit';

  @override
  String get a11yTextSize => 'Textgröße';

  @override
  String get a11yTextSmaller => 'Text verkleinern';

  @override
  String get a11yTextLarger => 'Text vergrößern';

  @override
  String get a11yTextReset => 'Standard-Textgröße';

  @override
  String get a11yUnderline => 'Links und Schaltflächen unterstreichen';

  @override
  String get a11yHighContrast => 'Hoher Kontrast (Gelb auf Schwarz)';

  @override
  String get a11yReduceMotion => 'Animationen reduzieren';

  @override
  String get themeLabel => 'Design';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Hell';

  @override
  String get themeDark => 'Dunkel';

  @override
  String get themeBlack => 'Schwarz (OLED)';

  @override
  String get accentLabel => 'Akzentfarbe';

  @override
  String get languageLabel => 'Sprache';

  @override
  String get loginTitle => 'Willkommen zu Hause';

  @override
  String get loginSubtitle =>
      'Ein Konto. Alle Ihre Geräte. Auf jedem Bildschirm.';

  @override
  String get email => 'E-Mail';

  @override
  String get password => 'Passwort';

  @override
  String get signIn => 'Anmelden';

  @override
  String get signUp => 'Konto erstellen';

  @override
  String get noAccount => 'Kein Konto? Jetzt erstellen';

  @override
  String get haveAccount => 'Schon ein Konto? Anmelden';

  @override
  String get signOut => 'Abmelden';

  @override
  String get demoModeBanner =>
      'Demo-Modus: Das Supabase-Backend ist noch nicht konfiguriert. Sie können sich mit einer beliebigen E-Mail-Adresse anmelden.';

  @override
  String get authErrorGeneric =>
      'Anmeldung fehlgeschlagen. Bitte Daten prüfen und erneut versuchen.';

  @override
  String get emailInvalid => 'Bitte eine gültige E-Mail-Adresse eingeben';

  @override
  String get passwordTooShort => 'Das Passwort muss mindestens 8 Zeichen haben';

  @override
  String get checkEmailConfirm =>
      'Bitte Postfach prüfen – wir haben einen Bestätigungslink gesendet.';

  @override
  String dashboardGreeting(String name) {
    return 'Guten Tag, $name';
  }

  @override
  String get dashboardSubtitle => 'Ihr Zuhause an einem Ort.';

  @override
  String get statDevices => 'Geräte';

  @override
  String get statRooms => 'Räume';

  @override
  String get statIntegrations => 'Integrationen';

  @override
  String get statAutomations => 'Automationen';

  @override
  String get dashboardEmptyTitle => 'Ihr Zuhause wartet auf die Verbindung';

  @override
  String get dashboardEmptyBody =>
      'Verbinden Sie Ihre Supla- und eWeLink-Konten. Geräte beider Systeme erscheinen hier gemeinsam – in Räumen, Szenen und Automationen.';

  @override
  String get dashboardIdeaTitle => 'Was keine andere App kann';

  @override
  String get dashboardIdeaBody =>
      'Ein Supla-Sensor kann ein Sonoff-Relais schalten. Eine Szene „Ich gehe“ schaltet alles aus – egal welche Marke.';

  @override
  String get integrationsTitle => 'Integrationen';

  @override
  String get integrationsSubtitle =>
      'Konto einmal verbinden – verfügbar auf all Ihren Geräten.';

  @override
  String get integrationSuplaDesc =>
      'Polnische Hausautomation: Relais, Rollläden, Tore, Thermometer, Zähler.';

  @override
  String get integrationEwelinkDesc =>
      'Sonoff- und eWeLink-kompatible Geräte: Steckdosen, Schalter, Sensoren.';

  @override
  String get statusNotConnected => 'Nicht verbunden';

  @override
  String get statusComingSoon => 'Demnächst';

  @override
  String get connect => 'Verbinden';

  @override
  String get connectComingSoon =>
      'Die Verbindung zu diesem Dienst kommt in der nächsten Version.';

  @override
  String get comingSoonTitle => 'Dieser Bereich ist im Aufbau';

  @override
  String get comingSoonBody =>
      'Er erscheint, sobald Sie die ersten Integrationen verbinden.';

  @override
  String get assistantTitle => 'Assistent';

  @override
  String get assistantOpen => 'Assistent öffnen';

  @override
  String get assistantClose => 'Assistent schließen';

  @override
  String get assistantGreeting =>
      'Hallo! Ich helfe Ihnen, eine Einstellung zu finden, einen Bildschirm zu öffnen oder eine App zu verbinden. Versuchen Sie: „Supla verbinden“, „Text vergrößern“, „hoher Kontrast“.';

  @override
  String get assistantHint => 'Schreiben Sie, was Sie suchen…';

  @override
  String get assistantSend => 'Senden';

  @override
  String get assistantNotUnderstood =>
      'Das verstehe ich noch nicht. Der vollständige KI-Assistent kommt bald – vorerst kann ich navigieren und Barrierefreiheit einstellen.';

  @override
  String assistantNavigating(String target) {
    return 'Ich bringe Sie zu: $target';
  }

  @override
  String get assistantDone => 'Erledigt!';

  @override
  String get assistantPreview => 'Vorschau';

  @override
  String get settingsAccount => 'Konto';

  @override
  String get settingsAppearance => 'Aussehen & Barrierefreiheit';

  @override
  String get settingsAbout => 'Über die App';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }
}
