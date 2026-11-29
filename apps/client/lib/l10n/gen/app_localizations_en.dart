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
  String get motto => 'SYSTEMS';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navRooms => 'Rooms';

  @override
  String get navDevices => 'Devices';

  @override
  String get navAutomations => 'Scenes';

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
  String get a11yUnderline => 'Underline all text';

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
      'Hi! I can help you control your home and find what you need. Try: “run scene Good night”, “turn on the living room light”, “show the kitchen”, “connect Supla”, “high contrast”.';

  @override
  String get assistantHint => 'Type what you are looking for…';

  @override
  String get assistantSend => 'Send';

  @override
  String get assistantNotUnderstood =>
      'I do not understand that yet. Try something simpler, e.g. “turn on the kitchen light” or “run scene Good night”.';

  @override
  String assistantNavigating(String target) {
    return 'Taking you to: $target';
  }

  @override
  String get assistantDone => 'Done!';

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
  String updateAvailable(String version) {
    return 'A new version $version is available';
  }

  @override
  String get updateDownload => 'Download';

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
  String oauthSoon(String provider) {
    return 'Sign-in with $provider will be available soon.';
  }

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

  @override
  String get integrationDemoDesc =>
      'Sample devices – try the app before connecting your own.';

  @override
  String get roleOwner => 'Owner';

  @override
  String get roleAdmin => 'Administrator';

  @override
  String get roleMember => 'Member';

  @override
  String get roleGuest => 'Guest (view only)';

  @override
  String get roleChild => 'Child';

  @override
  String get cmdOn => 'Turn on';

  @override
  String get cmdOff => 'Turn off';

  @override
  String get cmdToggle => 'Toggle';

  @override
  String cmdBrightness(int value) {
    return 'Brightness $value%';
  }

  @override
  String get cmdOpen => 'Open fully';

  @override
  String get cmdClose => 'Close fully';

  @override
  String get delete => 'Delete';

  @override
  String get save => 'Save';

  @override
  String get rename => 'Rename';

  @override
  String get nameRequired => 'Enter a name';

  @override
  String get genericError => 'Something went wrong. Please try again.';

  @override
  String get iconLabel => 'Icon';

  @override
  String get addRoom => 'Add room';

  @override
  String get roomName => 'Room name';

  @override
  String get noRoom => 'No room';

  @override
  String get roomsEmptyTitle => 'No rooms yet';

  @override
  String get roomsEmptyBody =>
      'Add rooms and assign devices – they will be easier to find, and the assistant will understand “show the kitchen”.';

  @override
  String roomActive(int count) {
    return 'active: $count';
  }

  @override
  String get roomNotFound => 'Room not found.';

  @override
  String get roomEmpty => 'There are no devices in this room yet.';

  @override
  String get assignDevices => 'Assign devices';

  @override
  String deleteRoomConfirm(String name) {
    return 'Delete room $name? Devices stay, just without a room.';
  }

  @override
  String get deviceOptions => 'Device options';

  @override
  String get renameDevice => 'Rename';

  @override
  String get deviceName => 'Device name';

  @override
  String get favoriteAdd => 'Add to favourites';

  @override
  String get favoriteRemove => 'Remove from favourites';

  @override
  String get favoritesTitle => 'Favourites';

  @override
  String get moveToRoom => 'Move to room';

  @override
  String get scenesTitle => 'Scenes';

  @override
  String get scenesSubtitle =>
      'One tap – many devices at once, whatever the brand.';

  @override
  String get scenesEmptyTitle => 'No scenes yet';

  @override
  String get scenesEmptyBody =>
      'Create a scene such as “Good night” – it turns off the lights and closes the blinds in one tap.';

  @override
  String get newScene => 'New scene';

  @override
  String get editScene => 'Edit scene';

  @override
  String get sceneName => 'Scene name';

  @override
  String get sceneActions => 'What should happen';

  @override
  String get sceneFromCurrent => 'Use current state';

  @override
  String get sceneFromCurrentHint =>
      'Set up your home the way you like it and save it as a scene in one click.';

  @override
  String get sceneNoActions => 'Select at least one device.';

  @override
  String sceneActionsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actions',
      one: '1 action',
      zero: 'no actions',
    );
    return '$_temp0';
  }

  @override
  String sceneRan(String name) {
    return 'Scene “$name” started';
  }

  @override
  String sceneRanPartial(String name, int failed, int total) {
    return 'Scene “$name”: $failed of $total commands failed';
  }

  @override
  String deleteSceneConfirm(String name) {
    return 'Delete scene $name?';
  }

  @override
  String get automationsComingTitle => 'Automations – coming soon';

  @override
  String get automationsComingBody =>
      'Cross-brand “if → then” rules, e.g. a Supla sensor switches on a Sonoff socket.';

  @override
  String get settingsHome => 'Home & members';

  @override
  String get homeName => 'Home name';

  @override
  String get homesLabel => 'Your homes';

  @override
  String get membersTitle => 'Members';

  @override
  String get you => '(you)';

  @override
  String get removeMember => 'Remove from home';

  @override
  String removeMemberConfirm(String name) {
    return 'Remove $name from the home?';
  }

  @override
  String get inviteMember => 'Invite member';

  @override
  String get inviteRole => 'Which role?';

  @override
  String get inviteCodeTitle => 'Invitation code';

  @override
  String get inviteCodeBody =>
      'Give this code to the person you invite. They enter it in Settings → Join a home. Single use, valid for 7 days.';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied';

  @override
  String get joinHome => 'Join a home';

  @override
  String get inviteCodeLabel => 'Invitation code';

  @override
  String get joinedHome => 'You joined the home';

  @override
  String get inviteInvalid => 'The code is invalid, used or expired.';

  @override
  String get leaveHome => 'Leave home';

  @override
  String leaveHomeConfirm(String name) {
    return 'Leave $name? You will lose access to its devices.';
  }

  @override
  String assistantSceneDone(String name) {
    return 'Starting scene “$name”';
  }

  @override
  String get assistantSubtitle => 'AI · without your personal data';

  @override
  String get assistantThinking => 'Thinking…';

  @override
  String get assistantRateLimited =>
      'Lots of questions at once – try again in a few minutes.';

  @override
  String get assistantAiUnavailable =>
      'The AI assistant is temporarily unavailable. Simple commands still work.';

  @override
  String get assistantNoPermission =>
      'You do not have permission to control this home.';

  @override
  String assistantActionsFailed(int count) {
    return 'Commands that failed: $count';
  }

  @override
  String get gateClosed => 'Closed';

  @override
  String get gateOpen => 'Open';

  @override
  String get gatePartial => 'Partially open';

  @override
  String get gateUnknown => 'State unknown (no sensor)';

  @override
  String get actionStep => 'Step';

  @override
  String get actionStepHint => 'Each press: open → stop → close → stop';

  @override
  String get commandSent => 'Command sent';

  @override
  String get calibrating => 'Calibrating…';

  @override
  String get detectedYes => 'Detected';

  @override
  String get detectedNo => 'Not detected';

  @override
  String get colorLabel => 'Colour';

  @override
  String get chooseColor => 'Choose colour';

  @override
  String get energyTotal => 'Energy consumed';

  @override
  String get energyReturned => 'Energy returned';

  @override
  String get energyReactive => 'Reactive energy';

  @override
  String get costLabel => 'Cost';

  @override
  String get pricePerUnit => 'Price per unit';

  @override
  String get readingsTitle => 'Readings';

  @override
  String get phasesTitle => 'Phases';

  @override
  String phaseLabel(int n) {
    return 'Phase $n';
  }

  @override
  String get voltageLabel => 'Voltage';

  @override
  String get currentLabel => 'Current';

  @override
  String get reactivePower => 'Reactive power';

  @override
  String get apparentPower => 'Apparent power';

  @override
  String get powerFactor => 'Power factor (cos φ)';

  @override
  String get phaseAngle => 'Phase angle';

  @override
  String get frequencyLabel => 'Frequency';

  @override
  String get meterReading => 'Meter reading';

  @override
  String get impulses => 'Impulses';

  @override
  String get impulsesPerUnit => 'Impulses per unit';

  @override
  String get rawState => 'Device state';

  @override
  String rawStateCount(int count) {
    return 'Details: $count values';
  }

  @override
  String get details => 'Details';

  @override
  String get deviceOnline => 'Online';

  @override
  String get historyTitle => 'History';

  @override
  String get range24h => '24 h';

  @override
  String get range7d => '7 days';

  @override
  String get range30d => '30 days';

  @override
  String get noHistory =>
      'No history yet. Readings are saved every 5 minutes – the chart will appear soon.';

  @override
  String get dailyUsage => 'Daily usage';

  @override
  String get usedInRange => 'Used in period';

  @override
  String get averageLabel => 'Average';

  @override
  String get minLabel => 'Minimum';

  @override
  String get maxLabel => 'Maximum';

  @override
  String get forecastTitle => 'Usage forecast';

  @override
  String get todayLabel => 'Today';

  @override
  String get monthLabel => 'This month';

  @override
  String get forecastLabel => 'forecast';

  @override
  String get soFarLabel => 'So far';

  @override
  String get confidenceLow => 'Rough forecast – less than a week of history.';

  @override
  String get confidenceMedium =>
      'The forecast improves after 3 weeks of history.';

  @override
  String get partialHistoryNote =>
      'History covers only part of the month, so \"so far\" may be understated.';

  @override
  String get anomaliesTitle => 'Unusual consumption';

  @override
  String get noAnomalies => 'No unusual consumption in this period.';

  @override
  String anomalyDetail(String peak, String expected) {
    return 'Peak $peak, usually $expected at this time';
  }

  @override
  String get phasesChart => 'Phases over time';

  @override
  String get dailyCounter => 'Daily usage';

  @override
  String get dailyTemperature => 'Daily temperature (min–max)';

  @override
  String get humidityChart => 'Humidity';

  @override
  String get profileTitle => 'Typical day (average power per hour)';

  @override
  String get weekdays => 'Weekdays';

  @override
  String get weekend => 'Weekend';

  @override
  String get analyticsUnavailable => 'Analytics is temporarily unavailable.';

  @override
  String get openSettings => 'Account settings';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get removePhoto => 'Remove photo';

  @override
  String get photoHint =>
      'PNG, JPG or WebP, max 2 MB. Visible to your home members.';

  @override
  String get photoTooLarge => 'The photo is too large (max 2 MB).';

  @override
  String get photoUpdated => 'Photo saved';

  @override
  String get nickname => 'Nickname';

  @override
  String get nicknameHint => 'This is how your home members will see you';

  @override
  String get nicknameInvalid => 'Nickname must be 2–40 characters';

  @override
  String get saved => 'Saved';

  @override
  String get changeEmail => 'Change e-mail';

  @override
  String get newEmail => 'New e-mail address';

  @override
  String emailChangeSent(String email) {
    return 'We sent a confirmation link to $email. The address changes after you click it (Supabase may also ask you to confirm on your current address).';
  }

  @override
  String get changePassword => 'Change password';

  @override
  String get currentPassword => 'Current password';

  @override
  String get newPassword => 'New password';

  @override
  String get repeatPassword => 'Repeat new password';

  @override
  String get passwordsDontMatch => 'Passwords do not match';

  @override
  String get wrongPassword => 'The current password is incorrect';

  @override
  String get passwordChanged => 'Password changed';

  @override
  String get syncedSettingsNote =>
      'Appearance, accessibility, language and the selected home are saved to your account – the same on every device.';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get orDivider => 'or';

  @override
  String get googleUnavailableDemo =>
      'Signing in with Google, Facebook and Microsoft works once the account server (Supabase) is connected.';

  @override
  String get twoFactorTitle => 'Two-step sign-in';

  @override
  String get twoFactorPrompt =>
      'Enter the 6-digit code from your authenticator app (e.g. Google Authenticator).';

  @override
  String get twoFactorCode => 'Code from the app';

  @override
  String get twoFactorVerify => 'Verify';

  @override
  String get twoFactorInvalid =>
      'The code is wrong or has expired. Try a new one.';

  @override
  String get twoFactorCodeFormat => 'The code has 6 digits';

  @override
  String get twoFactorUseOtherAccount => 'Use another account';

  @override
  String get securityTitle => 'Security';

  @override
  String get twoFactorOn =>
      'On – we ask for a code from your app when you sign in.';

  @override
  String get twoFactorOff =>
      'Off – your password or Google account is enough to sign in.';

  @override
  String get twoFactorEnable => 'Turn on';

  @override
  String get twoFactorDisable => 'Turn off';

  @override
  String get twoFactorStep1 =>
      'Install an authenticator app, e.g. Google Authenticator or Microsoft Authenticator.';

  @override
  String get twoFactorStep2 =>
      'Scan the QR code in the app or enter the key manually.';

  @override
  String get twoFactorStep3 => 'Enter the 6-digit code the app shows.';

  @override
  String get twoFactorSecret => 'Key';

  @override
  String get twoFactorCopy => 'Copy key';

  @override
  String get twoFactorCopied => 'Key copied';

  @override
  String get twoFactorOpenApp => 'Open in app';

  @override
  String get twoFactorEnabledMsg => 'Two-step sign-in is on';

  @override
  String get twoFactorDisabledMsg => 'Two-step sign-in has been turned off';

  @override
  String get twoFactorDisableConfirm =>
      'Turn off two-step sign-in? Your password alone will then be enough to sign in.';

  @override
  String get twoFactorDemo =>
      'Available once the account server (Supabase) is connected.';

  @override
  String get twoFactorDisableNeedsCode =>
      'To confirm it is you, enter the current code from your authenticator app.';

  @override
  String get setPassword => 'Set password';

  @override
  String get noPasswordYet =>
      'None – you sign in with Google, Facebook or Microsoft';

  @override
  String get setPasswordIntro =>
      'Set a password to also sign in with your e-mail. For security, we will send a code to your account e-mail.';

  @override
  String get sendEmailCode => 'Send code';

  @override
  String get emailCodeSent =>
      'We sent a code to your account e-mail. Enter it below with your new password.';

  @override
  String get emailCode => 'Code from the e-mail';

  @override
  String get wrongEmailCode => 'The e-mail code is wrong or has expired';

  @override
  String get navHistory => 'History';

  @override
  String get historySubtitle => 'Who did what and when – the last 7 days.';

  @override
  String get historyFilterActions => 'Actions';

  @override
  String get historyFilterStates => 'States';

  @override
  String get historyFilterChanges => 'Changes';

  @override
  String get historyEmpty => 'Nothing in the last 7 days.';

  @override
  String get historyToday => 'Today';

  @override
  String get historyYesterday => 'Yesterday';

  @override
  String get historySystem => 'Device';

  @override
  String get historySomeone => 'Someone';

  @override
  String get historyAssistant => 'via the assistant';

  @override
  String get historyOnline => 'Back online';

  @override
  String get historyOffline => 'Connection lost';

  @override
  String get historyNoRoom => 'no room';

  @override
  String historySceneRun(String name) {
    return 'Ran the scene “$name”';
  }

  @override
  String historyRoomCreated(String name) {
    return 'Added the room “$name”';
  }

  @override
  String historyRoomRenamed(String from, String to) {
    return 'Renamed the room “$from” to “$to”';
  }

  @override
  String historyRoomDeleted(String name) {
    return 'Deleted the room “$name”';
  }

  @override
  String historySceneCreated(String name) {
    return 'Added the scene “$name”';
  }

  @override
  String historySceneUpdated(String name) {
    return 'Edited the scene “$name”';
  }

  @override
  String historySceneDeleted(String name) {
    return 'Deleted the scene “$name”';
  }

  @override
  String historyDeviceRenamed(String from, String to) {
    return 'Renamed “$from” to “$to”';
  }

  @override
  String historyDeviceMoved(String device, String room) {
    return '$device → $room';
  }

  @override
  String historyMemberJoined(String name) {
    return '$name joined the home';
  }

  @override
  String historyMemberRemoved(String name) {
    return 'Removed from the home: $name';
  }

  @override
  String historyMemberRole(String name, String role) {
    return '$name: new role – $role';
  }

  @override
  String historyInviteCreated(String role) {
    return 'Created an invite ($role)';
  }

  @override
  String historyHomeRenamed(String to) {
    return 'Renamed the home to “$to”';
  }

  @override
  String historyIntegrationConnected(String provider) {
    return 'Connected $provider';
  }

  @override
  String historyIntegrationDisconnected(String provider) {
    return 'Disconnected $provider';
  }

  @override
  String get historyShowMore => 'Show older';

  @override
  String get emailNotConfirmed =>
      'This account is not confirmed yet. Click the link in the e-mail or send it again.';

  @override
  String get resendConfirmation => 'Send the e-mail again';

  @override
  String get confirmationResent =>
      'We sent a new link. Check your spam folder too.';

  @override
  String get emailRateLimited =>
      'Several e-mails were already sent – try again in a few minutes.';

  @override
  String get noticeNow => 'now';

  @override
  String get noticeMemberJoined => 'joined the home';

  @override
  String noticeYouJoined(String home) {
    return 'You joined “$home”';
  }

  @override
  String get historyTabUsers => 'Users';

  @override
  String historyMemberLeft(String name) {
    return '$name left the home';
  }

  @override
  String get noticeMemberLeft => 'left the home';

  @override
  String noticeMemberRemoved(String name) {
    return 'removed $name from the home';
  }

  @override
  String noticeRoleChanged(String name, String role) {
    return 'changed the role: $name – $role';
  }

  @override
  String noticeYourRole(String role) {
    return 'changed your role to: $role';
  }

  @override
  String noticeYouLeft(String home) {
    return 'You left “$home”';
  }

  @override
  String noticeYouWereRemoved(String home) {
    return 'You were removed from “$home”';
  }

  @override
  String noticeYouRemoved(String name) {
    return 'you removed $name from the home';
  }

  @override
  String noticeYouChangedRole(String name, String role) {
    return 'you changed the role: $name – $role';
  }

  @override
  String noticeHomeRenamed(String home) {
    return 'renamed the home to “$home”';
  }

  @override
  String noticeYouRenamedHome(String home) {
    return 'you renamed the home to “$home”';
  }

  @override
  String get termsTitle => 'Terms of Use';

  @override
  String get termsAcceptPrefix => 'By using the app, you accept the';

  @override
  String get termsOnlyInEnglish => '';

  @override
  String get trademarkNotice =>
      'Sviniarski Systems connects to SUPLA and eWeLink only through their official APIs, after you authorize it. SUPLA, eWeLink and other trademarks belong to their owners; the app is not affiliated with them.';

  @override
  String get openSourceLicenses => 'Open-source licenses';

  @override
  String get privacyTitle => 'Privacy Policy';

  @override
  String get continueWithFacebook => 'Continue with Facebook';

  @override
  String get continueWithMicrosoft => 'Continue with Microsoft';

  @override
  String get socialNoEmail =>
      'This platform did not share an e-mail address, and accounts in the app are tied to an e-mail. Sign in another way or add an e-mail in that platform’s settings.';

  @override
  String get checkingAccount => 'Checking your account…';

  @override
  String linkTitle(String provider) {
    return 'Connect sign-in with $provider';
  }

  @override
  String linkPrompt(String email, String provider) {
    return 'The account $email already exists. To sign in to it with $provider from now on, enter its password once.';
  }

  @override
  String get linkConfirm => 'Connect and sign in';

  @override
  String get linkWrongPassword => 'Incorrect password.';

  @override
  String get linkTooManyAttempts =>
      'Too many attempts. Try again in 15 minutes.';

  @override
  String get createPasswordTitle => 'Set a password for your account';

  @override
  String createPasswordPrompt(String email) {
    return 'The account $email is ready. Set a password: you can sign in with it by e-mail too, and it confirms it’s you when you connect other platforms.';
  }

  @override
  String get createPasswordSave => 'Save password and continue';

  @override
  String get signInMethods => 'Sign-in methods';

  @override
  String get navAdvanced => 'Advanced';

  @override
  String get navRules => 'Automations';

  @override
  String get more => 'More';

  @override
  String get edit => 'Edit';

  @override
  String get deviceRemoved => 'removed device';

  @override
  String get forgotPassword => 'Forgot your password?';

  @override
  String get resetPasswordDialogBody =>
      'Enter your account e-mail and we’ll send a link to set a new password.';

  @override
  String get resetPasswordSend => 'Send link';

  @override
  String get resetLinkSent =>
      'If an account with this address exists, we’ve sent it a link to set a new password.';

  @override
  String get resetPasswordTitle => 'Set a new password';

  @override
  String resetPasswordPrompt(String email) {
    return 'Enter a new password for $email.';
  }

  @override
  String get resetPasswordSave => 'Save new password';

  @override
  String get resetSamePassword =>
      'The new password must be different from the old one.';

  @override
  String get trigTurnsOn => 'turns on';

  @override
  String get trigTurnsOff => 'turns off';

  @override
  String get trigOpens => 'opens';

  @override
  String get trigCloses => 'closes';

  @override
  String get trigDetects => 'detects (e.g. motion)';

  @override
  String get trigClears => 'stops detecting';

  @override
  String get trigAbove => 'goes above';

  @override
  String get trigBelow => 'drops below';

  @override
  String get everyDay => 'Every day';

  @override
  String whenDevice(String device, String what) {
    return 'When $device $what';
  }

  @override
  String get automationsSubtitle =>
      '“If → then” rules for all your devices: at a set time or when something changes at home.';

  @override
  String get newAutomation => 'New automation';

  @override
  String get editAutomation => 'Edit automation';

  @override
  String get automationsEmptyTitle => 'No automations yet';

  @override
  String get automationsEmptyBody =>
      'For example: close the blinds at 10 pm, or turn on the driveway light when the gate opens.';

  @override
  String onlyBetween(String from, String to) {
    return 'Only $from–$to';
  }

  @override
  String lastRun(String time) {
    return 'Last run: $time';
  }

  @override
  String get automationsCloudNote =>
      'Automations run in the cloud – even when the app is closed. Every run appears in History.';

  @override
  String get deleteAutomationTitle => 'Delete automation?';

  @override
  String deleteAutomationBody(String name) {
    return 'The automation “$name” will stop working.';
  }

  @override
  String get automationNeedsValue => 'Enter a threshold value.';

  @override
  String get automationNeedsTrigger => 'Choose when the automation should run.';

  @override
  String get automationNeedsAction => 'Choose at least one action.';

  @override
  String get automationName => 'Automation name';

  @override
  String get automationEnabled => 'Enabled';

  @override
  String get automationWhen => 'When';

  @override
  String get triggerSchedule => 'At a time';

  @override
  String get triggerDevice => 'When a device';

  @override
  String get atTime => 'Time';

  @override
  String get everyDayHint => 'No days selected = every day.';

  @override
  String get noWatchableDevices => 'No devices whose state can be watched.';

  @override
  String get thresholdValue => 'Value';

  @override
  String get automationCondition => 'Condition';

  @override
  String get automationConditionHint =>
      'Optional – e.g. motion-sensor light only in the evening.';

  @override
  String get onlyBetweenToggle => 'Only between certain hours';

  @override
  String get fromTime => 'From';

  @override
  String get toTime => 'To';

  @override
  String get automationDo => 'Then do';

  @override
  String get runScenes => 'Run scenes';

  @override
  String get controlDevices => 'Control devices';

  @override
  String historyAutomationRun(String name) {
    return 'Automation “$name” ran';
  }

  @override
  String historyAutomationPartial(String name, int failed) {
    return 'Automation “$name”: $failed actions failed';
  }

  @override
  String get deleteAccountTitle => 'Delete account';

  @override
  String get deleteAccount => 'Delete account…';

  @override
  String get deleteAccountInfo =>
      'Deletes your account, profile and photo. Homes where you are the only member are removed with their devices and history; a home shared with others is handed over to one of them.';

  @override
  String get deleteAccountWarning =>
      'This cannot be undone. SUPLA and eWeLink connections in your homes are removed along with them.';

  @override
  String get deleteAccountConfirm => 'I understand – delete my account forever';

  @override
  String get deleteAccountForever => 'Delete forever';

  @override
  String get termsUpdatedTitle => 'We’ve updated the Terms of Use';

  @override
  String termsUpdatedBody(String date) {
    return 'A new version of the Terms applies from $date. What changed:';
  }

  @override
  String get termsAccept => 'I accept';

  @override
  String get voiceListening => 'Listening…';

  @override
  String get voiceSpeak => 'Speak a command';

  @override
  String get voiceStop => 'Stop listening';

  @override
  String get voiceRepliesOn => 'Read replies aloud';

  @override
  String get voiceRepliesOff => 'Stop reading replies';

  @override
  String historyAutomationCreated(String name) {
    return 'Automation “$name” created';
  }

  @override
  String historyAutomationUpdated(String name) {
    return 'Automation “$name” changed';
  }

  @override
  String historyAutomationDeleted(String name) {
    return 'Automation “$name” deleted';
  }

  @override
  String historyAutomationEnabled(String name) {
    return 'Automation “$name” turned on';
  }

  @override
  String historyAutomationDisabled(String name) {
    return 'Automation “$name” turned off';
  }

  @override
  String get integrationImouDesc =>
      'Imou cameras and recorders: live view and a snapshot on the gate or garage tile.';

  @override
  String get integrationHikvisionDesc =>
      'Hikvision cameras and recorders (Hik-Connect): live view and a snapshot while you operate the gate.';

  @override
  String get cameraOffline => 'The camera is offline.';

  @override
  String get cameraNoImage => 'Could not get an image.';

  @override
  String get cameraImage => 'Camera image';

  @override
  String get cameraLive => 'LIVE';

  @override
  String get chartPickDate => 'Pick a day';

  @override
  String chartUntil(String date) {
    return 'Until $date';
  }

  @override
  String get chartBackToNow => 'Back to now';

  @override
  String get chartZoomIn => 'Zoom in (Ctrl + mouse wheel)';

  @override
  String get chartZoomOut => 'Zoom out';

  @override
  String get chartZoomReset => 'Whole range';

  @override
  String get chartPanLeft => 'Earlier';

  @override
  String get chartPanRight => 'Later';

  @override
  String get layoutEdit => 'Edit layout';

  @override
  String get layoutDone => 'Done';

  @override
  String get layoutReset => 'Restore default';

  @override
  String get layoutResize => 'Resize tile';

  @override
  String get layoutHint =>
      'Drag a tile onto another one to change the order. All tiles have the same size. The layout is saved to your account.';

  @override
  String get liveClosed => 'Closed';

  @override
  String get liveOpen => 'Open';

  @override
  String get liveOpening => 'Opening…';

  @override
  String get liveClosing => 'Closing…';

  @override
  String liveStopped(int p) {
    return 'Stopped · $p% open';
  }

  @override
  String get liveUnknown => 'State unknown';

  @override
  String get liveShutterClosed => 'Closed';

  @override
  String get liveShutterOpen => 'Open';

  @override
  String liveShutterPartial(int p) {
    return '$p% closed';
  }

  @override
  String get liveShutterUp => 'Opening…';

  @override
  String get liveShutterDown => 'Closing…';

  @override
  String get liveNextUp => '↑ up';

  @override
  String get liveNextDown => '↓ down';

  @override
  String get liveNextStop => '■ stop';

  @override
  String get travelTitle => 'Opening time';

  @override
  String get travelHint =>
      'How long a full opening takes. The tile uses it to show how far the gate is while moving (the sensor only reports open / closed).';

  @override
  String travelSeconds(int s) {
    return '$s s';
  }

  @override
  String get cameraWatchLive => 'Watch live';

  @override
  String get cameraRefresh => 'Refresh image';

  @override
  String get cameraShow => 'Show camera image';

  @override
  String get previewCamera => 'Preview camera';

  @override
  String get previewCameraHint =>
      'After a command (e.g. open the gate) the tile shows this camera for 30 s.';

  @override
  String get previewCameraNone => 'No camera';

  @override
  String get imouNotConfigured =>
      'The Imou account is not configured in the Hub.';

  @override
  String camerasAssigned(int count) {
    return 'Cameras assigned: $count';
  }

  @override
  String get assignCamerasTitle => 'Cameras in this home';

  @override
  String get assignCamerasHint =>
      'Select the cameras from your installer account that household members should see.';

  @override
  String get noInstallerCameras =>
      'There are no cameras on the installer account. Add them in the maker’s app (e.g. Imou Life).';

  @override
  String get assignCameras => 'Assign cameras';

  @override
  String get changeCameras => 'Change cameras';

  @override
  String get camerasByInstaller =>
      'Cameras are connected by your Sviniarski installer.';

  @override
  String get connectImouAccount => 'Connect Imou account';

  @override
  String get imouLoginUnavailable => 'Signing in with Imou is not enabled yet.';

  @override
  String get imouConnectTitle => 'Imou account';

  @override
  String imouConnectedResult(int count, String snapshot) {
    return 'Connected. Cameras: $count. $snapshot';
  }

  @override
  String get imouSnapshotOk => 'Camera images work.';

  @override
  String imouSnapshotFailed(String code) {
    return 'Imou does not provide images for this connection (code $code).';
  }

  @override
  String imouConnectedNoList(String code) {
    return 'Connected, but Imou did not allow listing cameras (code $code).';
  }

  @override
  String get imouCodeInvalid =>
      'The Imou sign-in expired or was interrupted. Try again.';

  @override
  String get ok => 'OK';

  @override
  String get liveStoppedShort => 'Stopped';

  @override
  String get tileOpenLabel => 'open';

  @override
  String get tileHistoryActions => 'Actions';

  @override
  String get tileHistoryStates => 'Sensor states';

  @override
  String get tileHistoryEmpty => 'No entries from the last 7 days.';

  @override
  String get tileCameraPreview => 'Preview';

  @override
  String travelAuto(int s, int n) {
    return 'Measured automatically from the sensor: $s s (recent runs: $n).';
  }

  @override
  String travelSystem(int open, int close) {
    return 'From the system settings: opening $open s, closing $close s.';
  }

  @override
  String travelDefault(int s) {
    return 'Default $s s. After a few closings with the sensor the app measures it itself.';
  }

  @override
  String get travelManual => 'Set manually.';

  @override
  String get travelUseAuto => 'Estimate automatically';

  @override
  String get startupTitle => 'Start tab';

  @override
  String get startupRemember => 'Open a chosen tab on start';

  @override
  String get startupRememberOn =>
      'When launched, the app opens the tab chosen below.';

  @override
  String get startupRememberOff => 'Off — the app always opens the Dashboard.';

  @override
  String get startupLast => 'Last opened tab';

  @override
  String get startupLastHint => 'Pick up where you left off.';

  @override
  String get startupFavorite => 'Favourite tab';

  @override
  String get startupFavoriteHint =>
      'Always the same tab, wherever you left off.';

  @override
  String get startupFavoriteTab => 'Favourite tab';
}
