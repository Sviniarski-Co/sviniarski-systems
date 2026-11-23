// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Sviniarski Systems';

  @override
  String get motto => 'innovations for all generations';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navRooms => 'Rooms';

  @override
  String get navDevices => 'Devices';

  @override
  String get navAutomations => 'Automations';

  @override
  String get navIntegrations => 'Integrations';

  @override
  String get navSettings => 'Settings';

  @override
  String get navMenu => 'Menu';

  @override
  String get a11yTitle => 'Accessibility';

  @override
  String get a11yTextSize => 'Text size';

  @override
  String get a11yTextSmaller => 'Smaller text';

  @override
  String get a11yTextLarger => 'Larger text';

  @override
  String get a11yTextReset => 'Default text size';

  @override
  String get a11yUnderline => 'Underline links and buttons';

  @override
  String get a11yHighContrast => 'High contrast (yellow on black)';

  @override
  String get a11yReduceMotion => 'Reduce motion';

  @override
  String get themeLabel => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeBlack => 'Black (OLED)';

  @override
  String get accentLabel => 'Accent colour';

  @override
  String get languageLabel => 'Language';

  @override
  String get loginTitle => 'Welcome home';

  @override
  String get loginSubtitle => 'One account. All your devices. On every screen.';

  @override
  String get email => 'E-mail';

  @override
  String get password => 'Password';

  @override
  String get signIn => 'Sign in';

  @override
  String get signUp => 'Create account';

  @override
  String get noAccount => 'No account? Create one';

  @override
  String get haveAccount => 'Already have an account? Sign in';

  @override
  String get signOut => 'Sign out';

  @override
  String get demoModeBanner =>
      'Demo mode: the Supabase backend is not configured yet. You can sign in with any e-mail address.';

  @override
  String get authErrorGeneric =>
      'Sign-in failed. Check your details and try again.';

  @override
  String get emailInvalid => 'Enter a valid e-mail address';

  @override
  String get passwordTooShort => 'Password must be at least 8 characters';

  @override
  String get checkEmailConfirm =>
      'Check your inbox – we sent you a confirmation link.';

  @override
  String dashboardGreeting(String name) {
    return 'Hello, $name';
  }

  @override
  String get dashboardSubtitle => 'Here is your home, all in one place.';

  @override
  String get statDevices => 'Devices';

  @override
  String get statRooms => 'Rooms';

  @override
  String get statIntegrations => 'Integrations';

  @override
  String get statAutomations => 'Automations';

  @override
  String get dashboardEmptyTitle => 'Your home is waiting to be connected';

  @override
  String get dashboardEmptyBody =>
      'Connect your Supla and eWeLink accounts. Devices from both systems will appear here together – in rooms, scenes and automations.';

  @override
  String get dashboardIdeaTitle => 'What no other app can do';

  @override
  String get dashboardIdeaBody =>
      'A Supla sensor can switch on a Sonoff relay. One “Leaving home” scene turns everything off – whatever the brand.';

  @override
  String get integrationsTitle => 'Integrations';

  @override
  String get integrationsSubtitle =>
      'Connect an account once – it will be available on all your devices.';

  @override
  String get integrationSuplaDesc =>
      'Polish home automation: relays, blinds, gates, thermometers, meters.';

  @override
  String get integrationEwelinkDesc =>
      'Sonoff and eWeLink-compatible devices: sockets, switches, sensors.';

  @override
  String get statusNotConnected => 'Not connected';

  @override
  String get statusComingSoon => 'Coming soon';

  @override
  String get connect => 'Connect';

  @override
  String get connectComingSoon =>
      'Connecting to this service arrives in the next version.';

  @override
  String get comingSoonTitle => 'This section is under construction';

  @override
  String get comingSoonBody =>
      'It will appear once you connect your first integrations.';

  @override
  String get assistantTitle => 'Assistant';

  @override
  String get assistantOpen => 'Open assistant';

  @override
  String get assistantClose => 'Close assistant';

  @override
  String get assistantGreeting =>
      'Hi! I can help you find a setting, open a screen, connect an app or control your home. Try: “connect Supla”, “turn on the living room light”, “open the gate”, “high contrast”.';

  @override
  String get assistantHint => 'Type what you are looking for…';

  @override
  String get assistantSend => 'Send';

  @override
  String get assistantNotUnderstood =>
      'I don\'t understand that yet. The full AI assistant is coming soon – for now I can navigate and change accessibility settings.';

  @override
  String assistantNavigating(String target) {
    return 'Taking you to: $target';
  }

  @override
  String get assistantDone => 'Done!';

  @override
  String get assistantPreview => 'Preview';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsAppearance => 'Appearance & accessibility';

  @override
  String get settingsAbout => 'About';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get devicesEmptyTitle => 'No devices yet';

  @override
  String get devicesEmptyBody =>
      'Connect an integration and your devices will appear here automatically.';

  @override
  String get filterAll => 'All';

  @override
  String get deviceOffline => 'Offline';

  @override
  String get deviceOn => 'On';

  @override
  String get deviceOff => 'Off';

  @override
  String get brightnessLabel => 'Brightness';

  @override
  String positionOpen(int value) {
    return 'Open $value%';
  }

  @override
  String get actionOpen => 'Open';

  @override
  String get actionClose => 'Close';

  @override
  String get actionStop => 'Stop';

  @override
  String get actionOpenClose => 'Open / close';

  @override
  String get stateClosed => 'Closed';

  @override
  String get stateOpen => 'Open';

  @override
  String humidityLabel(String value) {
    return 'Humidity $value%';
  }

  @override
  String get powerLabel => 'Current power';

  @override
  String get commandFailed => 'Could not send the command';

  @override
  String get statusConnected => 'Connected';

  @override
  String get statusError => 'Sync error';

  @override
  String get disconnect => 'Disconnect';

  @override
  String disconnectConfirm(String provider) {
    return 'Disconnect $provider? Its devices will disappear from the app (nothing changes in $provider).';
  }

  @override
  String devicesCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count devices',
      one: '1 device',
      zero: 'no devices',
    );
    return '$_temp0';
  }

  @override
  String connectTitle(String provider) {
    return 'Connect $provider';
  }

  @override
  String connectOAuth(String provider) {
    return 'Sign in with $provider';
  }

  @override
  String get connectOAuthHint =>
      'Easiest: sign in to your account and approve access.';

  @override
  String oauthUnavailable(String provider) {
    return 'Sign-in with $provider will be available once the app is registered. For now, use a token below.';
  }

  @override
  String get orUseToken => 'or paste a personal access token';

  @override
  String get tokenLabel => 'Access token';

  @override
  String get suplaTokenHelp =>
      'Supla Cloud → My account → Integrations → Personal access tokens. Select: channels (read and execute actions), devices (read), account (read).';

  @override
  String get tokenInvalid => 'That does not look like a Supla token';

  @override
  String get cancel => 'Cancel';

  @override
  String connectedSnack(String provider) {
    return '$provider connected';
  }

  @override
  String connectFailed(String reason) {
    return 'Could not connect: $reason';
  }

  @override
  String get errTokenRejected =>
      'Supla rejected the token – check its permissions';

  @override
  String get errHubUnreachable => 'cannot reach the Hub';

  @override
  String get yourDevices => 'Your devices';

  @override
  String get seeAll => 'See all';

  @override
  String accountLabel(String label) {
    return 'Account: $label';
  }

  @override
  String assistantDeviceDone(String device) {
    return '$device: done';
  }
}
