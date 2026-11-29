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
  String get motto => 'SYSTEMS';

  @override
  String get navDashboard => 'Übersicht';

  @override
  String get navRooms => 'Räume';

  @override
  String get navDevices => 'Geräte';

  @override
  String get navAutomations => 'Szenen';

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
  String get a11yUnderline => 'Gesamten Text unterstreichen';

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
      'Hallo! Ich helfe beim Steuern Ihres Zuhauses. Versuchen Sie: „Szene Gute Nacht starten“, „Licht im Wohnzimmer an“, „zeig die Küche“, „Supla verbinden“, „hoher Kontrast“.';

  @override
  String get assistantHint => 'Schreiben Sie, was Sie suchen…';

  @override
  String get assistantSend => 'Senden';

  @override
  String get assistantNotUnderstood =>
      'Das verstehe ich noch nicht. Versuchen Sie es einfacher, z. B. „Licht in der Küche an“ oder „Szene Gute Nacht starten“.';

  @override
  String assistantNavigating(String target) {
    return 'Ich bringe Sie zu: $target';
  }

  @override
  String get assistantDone => 'Erledigt!';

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

  @override
  String updateAvailable(String version) {
    return 'Eine neue Version $version ist verfügbar';
  }

  @override
  String get updateDownload => 'Herunterladen';

  @override
  String get devicesEmptyTitle => 'Noch keine Geräte';

  @override
  String get devicesEmptyBody =>
      'Verbinden Sie eine Integration – Ihre Geräte erscheinen dann automatisch hier.';

  @override
  String get filterAll => 'Alle';

  @override
  String get deviceOffline => 'Offline';

  @override
  String get deviceOn => 'An';

  @override
  String get deviceOff => 'Aus';

  @override
  String get brightnessLabel => 'Helligkeit';

  @override
  String positionOpen(int value) {
    return 'Geöffnet $value%';
  }

  @override
  String get actionOpen => 'Öffnen';

  @override
  String get actionClose => 'Schließen';

  @override
  String get actionStop => 'Stopp';

  @override
  String get actionOpenClose => 'Öffnen / schließen';

  @override
  String get stateClosed => 'Geschlossen';

  @override
  String get stateOpen => 'Offen';

  @override
  String humidityLabel(String value) {
    return 'Luftfeuchte $value%';
  }

  @override
  String get powerLabel => 'Aktuelle Leistung';

  @override
  String get commandFailed => 'Befehl konnte nicht gesendet werden';

  @override
  String get statusConnected => 'Verbunden';

  @override
  String get statusError => 'Synchronisierungsfehler';

  @override
  String get disconnect => 'Trennen';

  @override
  String disconnectConfirm(String provider) {
    return '$provider trennen? Die Geräte verschwinden aus der App (in $provider ändert sich nichts).';
  }

  @override
  String devicesCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Geräte',
      one: '1 Gerät',
      zero: 'keine Geräte',
    );
    return '$_temp0';
  }

  @override
  String connectTitle(String provider) {
    return '$provider verbinden';
  }

  @override
  String connectOAuth(String provider) {
    return 'Mit $provider anmelden';
  }

  @override
  String get connectOAuthHint =>
      'Am einfachsten: im Konto anmelden und Zugriff bestätigen.';

  @override
  String oauthSoon(String provider) {
    return 'Die Anmeldung mit $provider ist bald verfügbar.';
  }

  @override
  String oauthUnavailable(String provider) {
    return 'Die Anmeldung mit $provider ist nach der App-Registrierung verfügbar. Nutzen Sie vorerst ein Token.';
  }

  @override
  String get orUseToken => 'oder ein persönliches Token einfügen';

  @override
  String get tokenLabel => 'Zugriffstoken';

  @override
  String get suplaTokenHelp =>
      'Supla Cloud → Mein Konto → Integrationen → Zugriffstokens. Auswählen: Kanäle (lesen, Aktionen ausführen), Geräte (lesen), Konto (lesen).';

  @override
  String get tokenInvalid => 'Das sieht nicht wie ein Supla-Token aus';

  @override
  String get cancel => 'Abbrechen';

  @override
  String connectedSnack(String provider) {
    return '$provider verbunden';
  }

  @override
  String connectFailed(String reason) {
    return 'Verbindung fehlgeschlagen: $reason';
  }

  @override
  String get errTokenRejected =>
      'Supla hat das Token abgelehnt – Berechtigungen prüfen';

  @override
  String get errHubUnreachable => 'Hub nicht erreichbar';

  @override
  String get yourDevices => 'Ihre Geräte';

  @override
  String get seeAll => 'Alle anzeigen';

  @override
  String accountLabel(String label) {
    return 'Konto: $label';
  }

  @override
  String assistantDeviceDone(String device) {
    return '$device: erledigt';
  }

  @override
  String get integrationDemoDesc =>
      'Beispielgeräte – testen Sie die App, bevor Sie eigene verbinden.';

  @override
  String get roleOwner => 'Eigentümer';

  @override
  String get roleAdmin => 'Administrator';

  @override
  String get roleMember => 'Mitglied';

  @override
  String get roleGuest => 'Gast (nur ansehen)';

  @override
  String get roleChild => 'Kind';

  @override
  String get cmdOn => 'Einschalten';

  @override
  String get cmdOff => 'Ausschalten';

  @override
  String get cmdToggle => 'Umschalten';

  @override
  String cmdBrightness(int value) {
    return 'Helligkeit $value%';
  }

  @override
  String get cmdOpen => 'Ganz öffnen';

  @override
  String get cmdClose => 'Ganz schließen';

  @override
  String get delete => 'Löschen';

  @override
  String get save => 'Speichern';

  @override
  String get rename => 'Umbenennen';

  @override
  String get nameRequired => 'Namen eingeben';

  @override
  String get genericError =>
      'Etwas ist schiefgelaufen. Bitte erneut versuchen.';

  @override
  String get iconLabel => 'Symbol';

  @override
  String get addRoom => 'Raum hinzufügen';

  @override
  String get roomName => 'Raumname';

  @override
  String get noRoom => 'Ohne Raum';

  @override
  String get roomsEmptyTitle => 'Noch keine Räume';

  @override
  String get roomsEmptyBody =>
      'Fügen Sie Räume hinzu und ordnen Sie Geräte zu – so finden Sie sie leichter, und der Assistent versteht „zeig die Küche“.';

  @override
  String roomActive(int count) {
    return 'aktiv: $count';
  }

  @override
  String get roomNotFound => 'Raum nicht gefunden.';

  @override
  String get roomEmpty => 'In diesem Raum sind noch keine Geräte.';

  @override
  String get assignDevices => 'Geräte zuordnen';

  @override
  String deleteRoomConfirm(String name) {
    return 'Raum $name löschen? Die Geräte bleiben, nur ohne Raum.';
  }

  @override
  String get deviceOptions => 'Geräteoptionen';

  @override
  String get renameDevice => 'Umbenennen';

  @override
  String get deviceName => 'Gerätename';

  @override
  String get favoriteAdd => 'Zu Favoriten hinzufügen';

  @override
  String get favoriteRemove => 'Aus Favoriten entfernen';

  @override
  String get favoritesTitle => 'Favoriten';

  @override
  String get moveToRoom => 'In Raum verschieben';

  @override
  String get scenesTitle => 'Szenen';

  @override
  String get scenesSubtitle =>
      'Ein Tippen – viele Geräte gleichzeitig, egal welche Marke.';

  @override
  String get scenesEmptyTitle => 'Noch keine Szenen';

  @override
  String get scenesEmptyBody =>
      'Erstellen Sie eine Szene wie „Gute Nacht“ – sie schaltet Licht aus und schließt Rollläden mit einem Tippen.';

  @override
  String get newScene => 'Neue Szene';

  @override
  String get editScene => 'Szene bearbeiten';

  @override
  String get sceneName => 'Szenenname';

  @override
  String get sceneActions => 'Was soll passieren';

  @override
  String get sceneFromCurrent => 'Aktuellen Zustand übernehmen';

  @override
  String get sceneFromCurrentHint =>
      'Richten Sie Ihr Zuhause nach Wunsch ein und speichern Sie es mit einem Klick als Szene.';

  @override
  String get sceneNoActions => 'Wählen Sie mindestens ein Gerät.';

  @override
  String sceneActionsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aktionen',
      one: '1 Aktion',
      zero: 'keine Aktionen',
    );
    return '$_temp0';
  }

  @override
  String sceneRan(String name) {
    return 'Szene „$name“ gestartet';
  }

  @override
  String sceneRanPartial(String name, int failed, int total) {
    return 'Szene „$name“: $failed von $total Befehlen fehlgeschlagen';
  }

  @override
  String deleteSceneConfirm(String name) {
    return 'Szene $name löschen?';
  }

  @override
  String get automationsComingTitle => 'Automationen – demnächst';

  @override
  String get automationsComingBody =>
      'Markenübergreifende „Wenn → Dann“-Regeln, z. B. ein Supla-Sensor schaltet eine Sonoff-Steckdose.';

  @override
  String get settingsHome => 'Zuhause & Mitglieder';

  @override
  String get homeName => 'Name des Zuhauses';

  @override
  String get homesLabel => 'Ihre Zuhause';

  @override
  String get membersTitle => 'Mitglieder';

  @override
  String get you => '(Sie)';

  @override
  String get removeMember => 'Aus dem Zuhause entfernen';

  @override
  String removeMemberConfirm(String name) {
    return '$name aus dem Zuhause entfernen?';
  }

  @override
  String get inviteMember => 'Mitglied einladen';

  @override
  String get inviteRole => 'Welche Rolle?';

  @override
  String get inviteCodeTitle => 'Einladungscode';

  @override
  String get inviteCodeBody =>
      'Geben Sie diesen Code weiter. Er wird unter Einstellungen → Zuhause beitreten eingegeben. Einmalig, 7 Tage gültig.';

  @override
  String get copy => 'Kopieren';

  @override
  String get copied => 'Kopiert';

  @override
  String get joinHome => 'Zuhause beitreten';

  @override
  String get inviteCodeLabel => 'Einladungscode';

  @override
  String get joinedHome => 'Sie sind dem Zuhause beigetreten';

  @override
  String get inviteInvalid =>
      'Der Code ist ungültig, verwendet oder abgelaufen.';

  @override
  String get leaveHome => 'Zuhause verlassen';

  @override
  String leaveHomeConfirm(String name) {
    return '$name verlassen? Sie verlieren den Zugriff auf die Geräte.';
  }

  @override
  String assistantSceneDone(String name) {
    return 'Starte Szene „$name“';
  }

  @override
  String get assistantSubtitle => 'KI · ohne Ihre persönlichen Daten';

  @override
  String get assistantThinking => 'Ich denke nach…';

  @override
  String get assistantRateLimited =>
      'Viele Fragen auf einmal – bitte in ein paar Minuten erneut versuchen.';

  @override
  String get assistantAiUnavailable =>
      'Der KI-Assistent ist vorübergehend nicht verfügbar. Einfache Befehle funktionieren weiterhin.';

  @override
  String get assistantNoPermission =>
      'Sie dürfen dieses Zuhause nicht steuern.';

  @override
  String assistantActionsFailed(int count) {
    return 'Fehlgeschlagene Befehle: $count';
  }

  @override
  String get gateClosed => 'Geschlossen';

  @override
  String get gateOpen => 'Offen';

  @override
  String get gatePartial => 'Teilweise offen';

  @override
  String get gateUnknown => 'Zustand unbekannt (kein Sensor)';

  @override
  String get actionStep => 'Schritt';

  @override
  String get actionStepHint =>
      'Jeder Druck: öffnen → Stopp → schließen → Stopp';

  @override
  String get commandSent => 'Befehl gesendet';

  @override
  String get calibrating => 'Kalibrierung…';

  @override
  String get detectedYes => 'Erkannt';

  @override
  String get detectedNo => 'Nicht erkannt';

  @override
  String get colorLabel => 'Farbe';

  @override
  String get chooseColor => 'Farbe wählen';

  @override
  String get energyTotal => 'Bezogene Energie';

  @override
  String get energyReturned => 'Eingespeiste Energie';

  @override
  String get energyReactive => 'Blindenergie';

  @override
  String get costLabel => 'Kosten';

  @override
  String get pricePerUnit => 'Preis pro Einheit';

  @override
  String get readingsTitle => 'Messwerte';

  @override
  String get phasesTitle => 'Phasen';

  @override
  String phaseLabel(int n) {
    return 'Phase $n';
  }

  @override
  String get voltageLabel => 'Spannung';

  @override
  String get currentLabel => 'Strom';

  @override
  String get reactivePower => 'Blindleistung';

  @override
  String get apparentPower => 'Scheinleistung';

  @override
  String get powerFactor => 'Leistungsfaktor (cos φ)';

  @override
  String get phaseAngle => 'Phasenwinkel';

  @override
  String get frequencyLabel => 'Frequenz';

  @override
  String get meterReading => 'Zählerstand';

  @override
  String get impulses => 'Impulse';

  @override
  String get impulsesPerUnit => 'Impulse pro Einheit';

  @override
  String get rawState => 'Gerätezustand';

  @override
  String rawStateCount(int count) {
    return 'Details: $count Werte';
  }

  @override
  String get details => 'Details';

  @override
  String get deviceOnline => 'Online';

  @override
  String get historyTitle => 'Verlauf';

  @override
  String get range24h => '24 Std.';

  @override
  String get range7d => '7 Tage';

  @override
  String get range30d => '30 Tage';

  @override
  String get noHistory =>
      'Noch kein Verlauf. Messwerte werden alle 5 Minuten gespeichert – das Diagramm erscheint bald.';

  @override
  String get dailyUsage => 'Täglicher Verbrauch';

  @override
  String get usedInRange => 'Verbrauch im Zeitraum';

  @override
  String get averageLabel => 'Durchschnitt';

  @override
  String get minLabel => 'Minimum';

  @override
  String get maxLabel => 'Maximum';

  @override
  String get forecastTitle => 'Verbrauchsprognose';

  @override
  String get todayLabel => 'Heute';

  @override
  String get monthLabel => 'Dieser Monat';

  @override
  String get forecastLabel => 'Prognose';

  @override
  String get soFarLabel => 'Bisher';

  @override
  String get confidenceLow =>
      'Grobe Prognose – weniger als eine Woche Verlauf.';

  @override
  String get confidenceMedium =>
      'Die Prognose wird nach 3 Wochen Verlauf genauer.';

  @override
  String get partialHistoryNote =>
      'Der Verlauf deckt nur einen Teil des Monats ab, „bisher“ kann zu niedrig sein.';

  @override
  String get anomaliesTitle => 'Ungewöhnlicher Verbrauch';

  @override
  String get noAnomalies => 'Kein ungewöhnlicher Verbrauch in diesem Zeitraum.';

  @override
  String anomalyDetail(String peak, String expected) {
    return 'Spitze $peak, üblich zu dieser Zeit $expected';
  }

  @override
  String get phasesChart => 'Phasen im Zeitverlauf';

  @override
  String get dailyCounter => 'Täglicher Verbrauch';

  @override
  String get dailyTemperature => 'Tagestemperatur (min–max)';

  @override
  String get humidityChart => 'Luftfeuchtigkeit';

  @override
  String get profileTitle => 'Typischer Tag (mittlere Leistung pro Stunde)';

  @override
  String get weekdays => 'Werktage';

  @override
  String get weekend => 'Wochenende';

  @override
  String get analyticsUnavailable =>
      'Die Analyse ist vorübergehend nicht verfügbar.';

  @override
  String get openSettings => 'Kontoeinstellungen';

  @override
  String get changePhoto => 'Foto ändern';

  @override
  String get removePhoto => 'Foto entfernen';

  @override
  String get photoHint =>
      'PNG, JPG oder WebP, max. 2 MB. Für Mitglieder sichtbar.';

  @override
  String get photoTooLarge => 'Das Foto ist zu groß (max. 2 MB).';

  @override
  String get photoUpdated => 'Foto gespeichert';

  @override
  String get nickname => 'Spitzname';

  @override
  String get nicknameHint => 'So sehen Sie die Mitglieder';

  @override
  String get nicknameInvalid => 'Der Spitzname muss 2–40 Zeichen haben';

  @override
  String get saved => 'Gespeichert';

  @override
  String get changeEmail => 'E-Mail ändern';

  @override
  String get newEmail => 'Neue E-Mail-Adresse';

  @override
  String emailChangeSent(String email) {
    return 'Wir haben einen Bestätigungslink an $email gesendet. Die Adresse ändert sich nach dem Klick (ggf. auch Bestätigung über die aktuelle Adresse).';
  }

  @override
  String get changePassword => 'Passwort ändern';

  @override
  String get currentPassword => 'Aktuelles Passwort';

  @override
  String get newPassword => 'Neues Passwort';

  @override
  String get repeatPassword => 'Neues Passwort wiederholen';

  @override
  String get passwordsDontMatch => 'Passwörter stimmen nicht überein';

  @override
  String get wrongPassword => 'Das aktuelle Passwort ist falsch';

  @override
  String get passwordChanged => 'Passwort geändert';

  @override
  String get syncedSettingsNote =>
      'Aussehen, Barrierefreiheit, Sprache und das gewählte Zuhause werden im Konto gespeichert – auf jedem Gerät gleich.';

  @override
  String get continueWithGoogle => 'Weiter mit Google';

  @override
  String get orDivider => 'oder';

  @override
  String get googleUnavailableDemo =>
      'Die Anmeldung mit Google, Facebook und Microsoft funktioniert, sobald der Kontoserver (Supabase) verbunden ist.';

  @override
  String get twoFactorTitle => 'Zwei-Schritt-Anmeldung';

  @override
  String get twoFactorPrompt =>
      'Gib den 6-stelligen Code aus deiner Authenticator-App ein (z. B. Google Authenticator).';

  @override
  String get twoFactorCode => 'Code aus der App';

  @override
  String get twoFactorVerify => 'Bestätigen';

  @override
  String get twoFactorInvalid =>
      'Der Code ist falsch oder abgelaufen. Versuche einen neuen.';

  @override
  String get twoFactorCodeFormat => 'Der Code hat 6 Ziffern';

  @override
  String get twoFactorUseOtherAccount => 'Anderes Konto verwenden';

  @override
  String get securityTitle => 'Sicherheit';

  @override
  String get twoFactorOn =>
      'An – bei der Anmeldung fragen wir nach einem Code aus deiner App.';

  @override
  String get twoFactorOff =>
      'Aus – zur Anmeldung reicht dein Passwort oder Google-Konto.';

  @override
  String get twoFactorEnable => 'Aktivieren';

  @override
  String get twoFactorDisable => 'Deaktivieren';

  @override
  String get twoFactorStep1 =>
      'Installiere eine Authenticator-App, z. B. Google Authenticator oder Microsoft Authenticator.';

  @override
  String get twoFactorStep2 =>
      'Scanne den QR-Code in der App oder gib den Schlüssel manuell ein.';

  @override
  String get twoFactorStep3 =>
      'Gib den 6-stelligen Code ein, den die App anzeigt.';

  @override
  String get twoFactorSecret => 'Schlüssel';

  @override
  String get twoFactorCopy => 'Schlüssel kopieren';

  @override
  String get twoFactorCopied => 'Schlüssel kopiert';

  @override
  String get twoFactorOpenApp => 'In App öffnen';

  @override
  String get twoFactorEnabledMsg => 'Zwei-Schritt-Anmeldung ist aktiviert';

  @override
  String get twoFactorDisabledMsg => 'Zwei-Schritt-Anmeldung wurde deaktiviert';

  @override
  String get twoFactorDisableConfirm =>
      'Zwei-Schritt-Anmeldung deaktivieren? Dann reicht allein dein Passwort zur Anmeldung.';

  @override
  String get twoFactorDemo =>
      'Verfügbar, sobald der Kontoserver (Supabase) verbunden ist.';

  @override
  String get twoFactorDisableNeedsCode =>
      'Gib zur Bestätigung den aktuellen Code aus deiner Authenticator-App ein.';

  @override
  String get setPassword => 'Passwort festlegen';

  @override
  String get noPasswordYet =>
      'Keins – du meldest dich mit Google, Facebook oder Microsoft an';

  @override
  String get setPasswordIntro =>
      'Lege ein Passwort fest, um dich auch per E-Mail anzumelden. Zur Sicherheit senden wir einen Code an die E-Mail-Adresse deines Kontos.';

  @override
  String get sendEmailCode => 'Code senden';

  @override
  String get emailCodeSent =>
      'Wir haben einen Code an die E-Mail-Adresse deines Kontos gesendet. Gib ihn unten mit deinem neuen Passwort ein.';

  @override
  String get emailCode => 'Code aus der E-Mail';

  @override
  String get wrongEmailCode =>
      'Der Code aus der E-Mail ist falsch oder abgelaufen';

  @override
  String get navHistory => 'Verlauf';

  @override
  String get historySubtitle => 'Wer hat was wann getan – die letzten 7 Tage.';

  @override
  String get historyFilterActions => 'Aktionen';

  @override
  String get historyFilterStates => 'Zustände';

  @override
  String get historyFilterChanges => 'Änderungen';

  @override
  String get historyEmpty => 'Keine Einträge in den letzten 7 Tagen.';

  @override
  String get historyToday => 'Heute';

  @override
  String get historyYesterday => 'Gestern';

  @override
  String get historySystem => 'Gerät';

  @override
  String get historySomeone => 'Jemand';

  @override
  String get historyAssistant => 'über den Assistenten';

  @override
  String get historyOnline => 'Wieder verbunden';

  @override
  String get historyOffline => 'Verbindung verloren';

  @override
  String get historyNoRoom => 'kein Raum';

  @override
  String historySceneRun(String name) {
    return 'Szene „$name“ gestartet';
  }

  @override
  String historyRoomCreated(String name) {
    return 'Raum „$name“ hinzugefügt';
  }

  @override
  String historyRoomRenamed(String from, String to) {
    return 'Raum „$from“ in „$to“ umbenannt';
  }

  @override
  String historyRoomDeleted(String name) {
    return 'Raum „$name“ gelöscht';
  }

  @override
  String historySceneCreated(String name) {
    return 'Szene „$name“ hinzugefügt';
  }

  @override
  String historySceneUpdated(String name) {
    return 'Szene „$name“ geändert';
  }

  @override
  String historySceneDeleted(String name) {
    return 'Szene „$name“ gelöscht';
  }

  @override
  String historyDeviceRenamed(String from, String to) {
    return '„$from“ in „$to“ umbenannt';
  }

  @override
  String historyDeviceMoved(String device, String room) {
    return '$device → $room';
  }

  @override
  String historyMemberJoined(String name) {
    return '$name ist dem Zuhause beigetreten';
  }

  @override
  String historyMemberRemoved(String name) {
    return 'Aus dem Zuhause entfernt: $name';
  }

  @override
  String historyMemberRole(String name, String role) {
    return '$name: neue Rolle – $role';
  }

  @override
  String historyInviteCreated(String role) {
    return 'Einladung erstellt ($role)';
  }

  @override
  String historyHomeRenamed(String to) {
    return 'Zuhause in „$to“ umbenannt';
  }

  @override
  String historyIntegrationConnected(String provider) {
    return '$provider verbunden';
  }

  @override
  String historyIntegrationDisconnected(String provider) {
    return '$provider getrennt';
  }

  @override
  String get historyShowMore => 'Ältere anzeigen';

  @override
  String get emailNotConfirmed =>
      'Dieses Konto ist noch nicht bestätigt. Klicke auf den Link in der E-Mail oder sende sie erneut.';

  @override
  String get resendConfirmation => 'E-Mail erneut senden';

  @override
  String get confirmationResent =>
      'Wir haben einen neuen Link gesendet. Sieh auch im Spam-Ordner nach.';

  @override
  String get emailRateLimited =>
      'Es wurden bereits mehrere E-Mails gesendet – versuche es in ein paar Minuten erneut.';

  @override
  String get noticeNow => 'jetzt';

  @override
  String get noticeMemberJoined => 'ist dem Zuhause beigetreten';

  @override
  String noticeYouJoined(String home) {
    return 'Du bist „$home“ beigetreten';
  }

  @override
  String get historyTabUsers => 'Benutzer';

  @override
  String historyMemberLeft(String name) {
    return '$name hat das Zuhause verlassen';
  }

  @override
  String get noticeMemberLeft => 'hat das Zuhause verlassen';

  @override
  String noticeMemberRemoved(String name) {
    return 'hat $name aus dem Zuhause entfernt';
  }

  @override
  String noticeRoleChanged(String name, String role) {
    return 'hat die Rolle geändert: $name – $role';
  }

  @override
  String noticeYourRole(String role) {
    return 'hat deine Rolle geändert: $role';
  }

  @override
  String noticeYouLeft(String home) {
    return 'Du hast „$home“ verlassen';
  }

  @override
  String noticeYouWereRemoved(String home) {
    return 'Du wurdest aus „$home“ entfernt';
  }

  @override
  String noticeYouRemoved(String name) {
    return 'du hast $name aus dem Zuhause entfernt';
  }

  @override
  String noticeYouChangedRole(String name, String role) {
    return 'du hast die Rolle geändert: $name – $role';
  }

  @override
  String noticeHomeRenamed(String home) {
    return 'hat das Zuhause in „$home“ umbenannt';
  }

  @override
  String noticeYouRenamedHome(String home) {
    return 'du hast das Zuhause in „$home“ umbenannt';
  }

  @override
  String get termsTitle => 'Nutzungsbedingungen';

  @override
  String get termsAcceptPrefix => 'Mit der Nutzung der App akzeptieren Sie die';

  @override
  String get termsOnlyInEnglish =>
      'Die Nutzungsbedingungen sind derzeit auf Englisch verfügbar. Maßgeblich ist die polnische Fassung.';

  @override
  String get trademarkNotice =>
      'Sviniarski Systems verbindet sich mit SUPLA und eWeLink ausschließlich über deren offizielle APIs, nachdem Sie dies autorisiert haben. SUPLA, eWeLink und andere Marken gehören ihren Inhabern; die App ist nicht mit ihnen verbunden.';

  @override
  String get openSourceLicenses => 'Open-Source-Lizenzen';

  @override
  String get privacyTitle => 'Datenschutzerklärung';

  @override
  String get continueWithFacebook => 'Weiter mit Facebook';

  @override
  String get continueWithMicrosoft => 'Weiter mit Microsoft';

  @override
  String get socialNoEmail =>
      'Diese Plattform hat keine E-Mail-Adresse übermittelt, Konten in der App sind aber an eine E-Mail gebunden. Melde dich anders an oder hinterlege eine E-Mail in den Einstellungen der Plattform.';

  @override
  String get checkingAccount => 'Konto wird geprüft…';

  @override
  String linkTitle(String provider) {
    return 'Anmeldung mit $provider verbinden';
  }

  @override
  String linkPrompt(String email, String provider) {
    return 'Das Konto $email existiert bereits. Um dich künftig mit $provider anzumelden, gib einmalig das Passwort dieses Kontos ein.';
  }

  @override
  String get linkConfirm => 'Verbinden und anmelden';

  @override
  String get linkWrongPassword => 'Falsches Passwort.';

  @override
  String get linkTooManyAttempts =>
      'Zu viele Versuche. Versuche es in 15 Minuten erneut.';

  @override
  String get createPasswordTitle => 'Passwort für dein Konto festlegen';

  @override
  String createPasswordPrompt(String email) {
    return 'Das Konto $email ist bereit. Lege ein Passwort fest: Damit meldest du dich auch per E-Mail an und bestätigst beim Verbinden weiterer Plattformen, dass du es bist.';
  }

  @override
  String get createPasswordSave => 'Passwort speichern und weiter';

  @override
  String get signInMethods => 'Anmeldemethoden';

  @override
  String get navAdvanced => 'Erweitert';

  @override
  String get navRules => 'Automationen';

  @override
  String get more => 'Mehr';

  @override
  String get edit => 'Bearbeiten';

  @override
  String get deviceRemoved => 'entferntes Gerät';

  @override
  String get forgotPassword => 'Passwort vergessen?';

  @override
  String get resetPasswordDialogBody =>
      'Gib die E-Mail deines Kontos ein – wir senden dir einen Link zum Festlegen eines neuen Passworts.';

  @override
  String get resetPasswordSend => 'Link senden';

  @override
  String get resetLinkSent =>
      'Falls ein Konto mit dieser Adresse existiert, haben wir einen Link zum Festlegen eines neuen Passworts gesendet.';

  @override
  String get resetPasswordTitle => 'Neues Passwort festlegen';

  @override
  String resetPasswordPrompt(String email) {
    return 'Gib ein neues Passwort für $email ein.';
  }

  @override
  String get resetPasswordSave => 'Neues Passwort speichern';

  @override
  String get resetSamePassword =>
      'Das neue Passwort muss sich vom alten unterscheiden.';

  @override
  String get trigTurnsOn => 'eingeschaltet wird';

  @override
  String get trigTurnsOff => 'ausgeschaltet wird';

  @override
  String get trigOpens => 'geöffnet wird';

  @override
  String get trigCloses => 'geschlossen wird';

  @override
  String get trigDetects => 'etwas erkennt (z. B. Bewegung)';

  @override
  String get trigClears => 'nichts mehr erkennt';

  @override
  String get trigAbove => 'überschreitet';

  @override
  String get trigBelow => 'unterschreitet';

  @override
  String get everyDay => 'Täglich';

  @override
  String whenDevice(String device, String what) {
    return 'Wenn $device $what';
  }

  @override
  String get automationsSubtitle =>
      '„Wenn → dann“-Regeln für alle Geräte: zu einer festen Zeit oder wenn sich zu Hause etwas ändert.';

  @override
  String get newAutomation => 'Neue Automation';

  @override
  String get editAutomation => 'Automation bearbeiten';

  @override
  String get automationsEmptyTitle => 'Noch keine Automationen';

  @override
  String get automationsEmptyBody =>
      'Zum Beispiel: um 22 Uhr die Rollläden schließen oder das Licht in der Einfahrt einschalten, wenn das Tor aufgeht.';

  @override
  String onlyBetween(String from, String to) {
    return 'Nur $from–$to';
  }

  @override
  String lastRun(String time) {
    return 'Zuletzt: $time';
  }

  @override
  String get automationsCloudNote =>
      'Automationen laufen in der Cloud – auch wenn die App geschlossen ist. Jede Ausführung steht im Verlauf.';

  @override
  String get deleteAutomationTitle => 'Automation löschen?';

  @override
  String deleteAutomationBody(String name) {
    return 'Die Automation „$name“ wird nicht mehr ausgeführt.';
  }

  @override
  String get automationNeedsValue => 'Gib einen Schwellenwert ein.';

  @override
  String get automationNeedsTrigger =>
      'Wähle, wann die Automation ausgeführt werden soll.';

  @override
  String get automationNeedsAction => 'Wähle mindestens eine Aktion.';

  @override
  String get automationName => 'Name der Automation';

  @override
  String get automationEnabled => 'Aktiv';

  @override
  String get automationWhen => 'Wann';

  @override
  String get triggerSchedule => 'Zu einer Uhrzeit';

  @override
  String get triggerDevice => 'Wenn ein Gerät';

  @override
  String get atTime => 'Uhrzeit';

  @override
  String get everyDayHint => 'Keine Tage gewählt = täglich.';

  @override
  String get noWatchableDevices =>
      'Keine Geräte, deren Zustand beobachtet werden kann.';

  @override
  String get thresholdValue => 'Wert';

  @override
  String get automationCondition => 'Bedingung';

  @override
  String get automationConditionHint =>
      'Optional – z. B. Licht per Bewegungsmelder nur abends.';

  @override
  String get onlyBetweenToggle => 'Nur zu bestimmten Zeiten';

  @override
  String get fromTime => 'Von';

  @override
  String get toTime => 'Bis';

  @override
  String get automationDo => 'Dann';

  @override
  String get runScenes => 'Szenen starten';

  @override
  String get controlDevices => 'Geräte steuern';

  @override
  String historyAutomationRun(String name) {
    return 'Automation „$name“ ausgeführt';
  }

  @override
  String historyAutomationPartial(String name, int failed) {
    return 'Automation „$name“: $failed Aktionen fehlgeschlagen';
  }

  @override
  String get deleteAccountTitle => 'Konto löschen';

  @override
  String get deleteAccount => 'Konto löschen…';

  @override
  String get deleteAccountInfo =>
      'Löscht Konto, Profil und Foto. Zuhause, in denen du allein bist, werden mit Geräten und Verlauf entfernt; ein geteiltes Zuhause geht an ein anderes Mitglied über.';

  @override
  String get deleteAccountWarning =>
      'Das kann nicht rückgängig gemacht werden. SUPLA- und eWeLink-Verbindungen deiner Zuhause werden mit ihnen entfernt.';

  @override
  String get deleteAccountConfirm => 'Ich verstehe – Konto endgültig löschen';

  @override
  String get deleteAccountForever => 'Endgültig löschen';

  @override
  String get termsUpdatedTitle =>
      'Wir haben die Nutzungsbedingungen aktualisiert';

  @override
  String termsUpdatedBody(String date) {
    return 'Ab $date gilt eine neue Version der Bedingungen. Was sich geändert hat:';
  }

  @override
  String get termsAccept => 'Ich akzeptiere';

  @override
  String get voiceListening => 'Ich höre zu…';

  @override
  String get voiceSpeak => 'Befehl sprechen';

  @override
  String get voiceStop => 'Zuhören beenden';

  @override
  String get voiceRepliesOn => 'Antworten vorlesen';

  @override
  String get voiceRepliesOff => 'Antworten nicht vorlesen';

  @override
  String historyAutomationCreated(String name) {
    return 'Automation „$name“ erstellt';
  }

  @override
  String historyAutomationUpdated(String name) {
    return 'Automation „$name“ geändert';
  }

  @override
  String historyAutomationDeleted(String name) {
    return 'Automation „$name“ gelöscht';
  }

  @override
  String historyAutomationEnabled(String name) {
    return 'Automation „$name“ aktiviert';
  }

  @override
  String historyAutomationDisabled(String name) {
    return 'Automation „$name“ deaktiviert';
  }

  @override
  String get integrationImouDesc =>
      'Imou-Kameras und Rekorder: Livebild und Schnappschuss auf der Tor- oder Garagenkachel.';

  @override
  String get integrationHikvisionDesc =>
      'Hikvision-Kameras und Rekorder (Hik-Connect): Livebild und Schnappschuss beim Steuern des Tors.';

  @override
  String get cameraOffline => 'Die Kamera ist offline.';

  @override
  String get cameraNoImage => 'Bild konnte nicht geladen werden.';

  @override
  String get cameraImage => 'Kamerabild';

  @override
  String get cameraLive => 'LIVE';

  @override
  String get chartPickDate => 'Tag wählen';

  @override
  String chartUntil(String date) {
    return 'Bis $date';
  }

  @override
  String get chartBackToNow => 'Zurück zu jetzt';

  @override
  String get chartZoomIn => 'Vergrößern (Strg + Mausrad)';

  @override
  String get chartZoomOut => 'Verkleinern';

  @override
  String get chartZoomReset => 'Ganzer Bereich';

  @override
  String get chartPanLeft => 'Früher';

  @override
  String get chartPanRight => 'Später';

  @override
  String get layoutEdit => 'Layout bearbeiten';

  @override
  String get layoutDone => 'Fertig';

  @override
  String get layoutReset => 'Standard wiederherstellen';

  @override
  String get layoutResize => 'Kachelgröße ändern';

  @override
  String get layoutHint =>
      'Ziehen Sie eine Kachel auf eine andere, um die Reihenfolge zu ändern. Alle Kacheln sind gleich groß. Das Layout wird in Ihrem Konto gespeichert.';

  @override
  String get liveClosed => 'Geschlossen';

  @override
  String get liveOpen => 'Offen';

  @override
  String get liveOpening => 'Öffnet…';

  @override
  String get liveClosing => 'Schließt…';

  @override
  String liveStopped(int p) {
    return 'Angehalten · $p% offen';
  }

  @override
  String get liveUnknown => 'Zustand unbekannt';

  @override
  String get liveShutterClosed => 'Geschlossen';

  @override
  String get liveShutterOpen => 'Offen';

  @override
  String liveShutterPartial(int p) {
    return 'Zu $p% geschlossen';
  }

  @override
  String get liveShutterUp => 'Öffnet…';

  @override
  String get liveShutterDown => 'Schließt…';

  @override
  String get liveNextUp => '↑ hoch';

  @override
  String get liveNextDown => '↓ runter';

  @override
  String get liveNextStop => '■ Stopp';

  @override
  String get travelTitle => 'Öffnungszeit';

  @override
  String get travelHint =>
      'Wie lange eine volle Öffnung dauert. Daraus berechnet die Kachel die Position während der Fahrt (der Sensor meldet nur offen / geschlossen).';

  @override
  String travelSeconds(int s) {
    return '$s s';
  }

  @override
  String get cameraWatchLive => 'Live ansehen';

  @override
  String get cameraRefresh => 'Bild aktualisieren';

  @override
  String get cameraShow => 'Kamerabild anzeigen';

  @override
  String get previewCamera => 'Vorschaukamera';

  @override
  String get previewCameraHint =>
      'Nach einem Befehl (z. B. Tor öffnen) zeigt die Kachel 30 s lang diese Kamera.';

  @override
  String get previewCameraNone => 'Keine Kamera';

  @override
  String get imouNotConfigured =>
      'Das Imou-Konto ist im Hub nicht eingerichtet.';

  @override
  String camerasAssigned(int count) {
    return 'Kameras zugewiesen: $count';
  }

  @override
  String get assignCamerasTitle => 'Kameras in diesem Zuhause';

  @override
  String get assignCamerasHint =>
      'Wähle die Kameras aus deinem Installateurkonto, die die Bewohner sehen sollen.';

  @override
  String get noInstallerCameras =>
      'Im Installateurkonto sind keine Kameras. Füge sie in der Hersteller-App hinzu (z. B. Imou Life).';

  @override
  String get assignCameras => 'Kameras zuweisen';

  @override
  String get changeCameras => 'Kameras ändern';

  @override
  String get camerasByInstaller =>
      'Kameras verbindet dein Sviniarski-Installateur.';

  @override
  String get connectImouAccount => 'Imou-Konto verbinden';

  @override
  String get imouLoginUnavailable =>
      'Die Anmeldung mit Imou ist noch nicht aktiviert.';

  @override
  String get imouConnectTitle => 'Imou-Konto';

  @override
  String imouConnectedResult(int count, String snapshot) {
    return 'Verbunden. Kameras: $count. $snapshot';
  }

  @override
  String get imouSnapshotOk => 'Kamerabilder funktionieren.';

  @override
  String imouSnapshotFailed(String code) {
    return 'Imou liefert für diese Verbindung keine Bilder (Code $code).';
  }

  @override
  String imouConnectedNoList(String code) {
    return 'Verbunden, aber Imou erlaubt keine Kameraliste (Code $code).';
  }

  @override
  String get imouCodeInvalid =>
      'Die Imou-Anmeldung ist abgelaufen oder wurde unterbrochen. Versuche es erneut.';

  @override
  String get ok => 'OK';

  @override
  String get liveStoppedShort => 'Angehalten';

  @override
  String get tileOpenLabel => 'offen';

  @override
  String get tileHistoryActions => 'Aktionen';

  @override
  String get tileHistoryStates => 'Sensorzustände';

  @override
  String get tileHistoryEmpty => 'Keine Einträge aus den letzten 7 Tagen.';

  @override
  String get tileCameraPreview => 'Vorschau';

  @override
  String travelAuto(int s, int n) {
    return 'Automatisch vom Sensor gemessen: $s s (letzte Fahrten: $n).';
  }

  @override
  String travelSystem(int open, int close) {
    return 'Aus den Systemeinstellungen: Öffnen $open s, Schließen $close s.';
  }

  @override
  String travelDefault(int s) {
    return 'Standard $s s. Nach einigen Schließvorgängen mit Sensor misst die App die Zeit selbst.';
  }

  @override
  String get travelManual => 'Manuell eingestellt.';

  @override
  String get travelUseAuto => 'Automatisch schätzen';

  @override
  String get startupTitle => 'Starttab';

  @override
  String get startupRemember => 'Beim Start einen gewählten Tab öffnen';

  @override
  String get startupRememberOn =>
      'Beim Start öffnet die App den unten gewählten Tab.';

  @override
  String get startupRememberOff => 'Aus — die App öffnet immer die Übersicht.';

  @override
  String get startupLast => 'Zuletzt geöffneter Tab';

  @override
  String get startupLastHint => 'Weitermachen, wo du aufgehört hast.';

  @override
  String get startupFavorite => 'Lieblingstab';

  @override
  String get startupFavoriteHint =>
      'Immer derselbe Tab, egal wo du aufgehört hast.';

  @override
  String get startupFavoriteTab => 'Lieblingstab';
}
