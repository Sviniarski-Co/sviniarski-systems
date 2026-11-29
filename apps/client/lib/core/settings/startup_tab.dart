import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../router.dart';
import 'app_settings.dart';

/// Którą kartę otworzyć po uruchomieniu aplikacji.
enum StartupMode {
  /// Ostatnio otwarta karta.
  last,

  /// Ulubiona karta wybrana w Ustawieniach.
  favorite,
}

/// Karty, które można wybrać jako ulubione (bez „Zaawansowanych”, które
/// same przekierowują na Sceny, i bez stron użytkownika).
const startupTabs = <AppDestination>[
  AppDestination.dashboard,
  AppDestination.devices,
  AppDestination.rooms,
  AppDestination.scenes,
  AppDestination.integrations,
  AppDestination.automations,
  AppDestination.history,
  AppDestination.settings,
];

/// Ustawienie karty startowej. Zapisane na urządzeniu — tak jak ostatnio
/// otwarta karta — bo o tym, co otworzyć, aplikacja decyduje jeszcze przed
/// wczytaniem profilu.
@immutable
class StartupTabSettings {
  const StartupTabSettings({
    this.enabled = true,
    this.mode = StartupMode.last,
    this.favorite = AppDestination.dashboard,
    this.lastTab,
  });

  /// Wyłączone = zawsze Pulpit.
  final bool enabled;
  final StartupMode mode;
  final AppDestination favorite;

  /// Ostatnio otwarta karta (na tym urządzeniu).
  final AppDestination? lastTab;

  /// Karta, od której aplikacja zaczyna.
  AppDestination get startTab {
    if (!enabled) return AppDestination.dashboard;
    return switch (mode) {
      StartupMode.last => lastTab ?? AppDestination.dashboard,
      StartupMode.favorite => favorite,
    };
  }

  String get startPath => startTab.path;

  StartupTabSettings copyWith({
    bool? enabled,
    StartupMode? mode,
    AppDestination? favorite,
    AppDestination? lastTab,
  }) =>
      StartupTabSettings(
        enabled: enabled ?? this.enabled,
        mode: mode ?? this.mode,
        favorite: favorite ?? this.favorite,
        lastTab: lastTab ?? this.lastTab,
      );
}

/// Karta (pozycja menu lub zakładka), do której należy dany adres —
/// np. /devices/abc → Urządzenia, /advanced/scenes/new → Sceny.
/// null, gdy adresu nie da się zapamiętać jako karty (np. konto).
AppDestination? tabForLocation(String location) {
  final d = AppDestination.fromLocation(location);
  if (d == AppDestination.dashboard && location != '/') return null;
  return startupTabs.contains(d) ? d : null;
}

final startupTabProvider =
    NotifierProvider<StartupTabController, StartupTabSettings>(StartupTabController.new);

class StartupTabController extends Notifier<StartupTabSettings> {
  static const _kEnabled = 'startupEnabled';
  static const _kMode = 'startupMode';
  static const _kFavorite = 'startupFavorite';
  static const _kLast = 'lastTab';

  SharedPreferences get _prefs => ref.read(sharedPrefsProvider);

  static AppDestination? _tab(String? name) {
    final d = AppDestination.values.asNameMap()[name];
    return d != null && startupTabs.contains(d) ? d : null;
  }

  @override
  StartupTabSettings build() {
    final p = ref.read(sharedPrefsProvider);
    return StartupTabSettings(
      enabled: p.getBool(_kEnabled) ?? true,
      mode: StartupMode.values.asNameMap()[p.getString(_kMode)] ?? StartupMode.last,
      favorite: _tab(p.getString(_kFavorite)) ?? AppDestination.dashboard,
      lastTab: _tab(p.getString(_kLast)),
    );
  }

  void setEnabled(bool value) {
    state = state.copyWith(enabled: value);
    _prefs.setBool(_kEnabled, value);
  }

  void setMode(StartupMode mode) {
    state = state.copyWith(mode: mode);
    _prefs.setString(_kMode, mode.name);
  }

  void setFavorite(AppDestination tab) {
    if (!startupTabs.contains(tab)) return;
    state = state.copyWith(favorite: tab);
    _prefs.setString(_kFavorite, tab.name);
  }

  /// Wołane przy każdej zmianie adresu w aplikacji.
  void remember(String location) {
    final tab = tabForLocation(location);
    if (tab == null || tab == state.lastTab) return;
    state = state.copyWith(lastTab: tab);
    _prefs.setString(_kLast, tab.name);
  }
}
