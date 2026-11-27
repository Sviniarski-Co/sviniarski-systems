import 'dart:async';
import 'dart:convert';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/auth/auth_repository.dart';
import '../core/settings/app_settings.dart';
import '../features/dashboard/dashboard_layout.dart';
import 'motion_state.dart';
import 'account_repository.dart';
import 'home_context.dart';

/// Synchronizuje ustawienia z kontem użytkownika:
///  - po zalogowaniu (na dowolnym urządzeniu) wczytuje wygląd, dostępność,
///    język i wybrany dom z profilu,
///  - każdą zmianę zapisuje do profilu (z małym opóźnieniem).
/// Dzięki temu ustawienia należą do konta, a nie do urządzenia.
final preferencesSyncProvider = Provider<void>((ref) {
  String? loadedFor;
  String? lastSaved;
  Timer? debounce;
  ref.onDispose(() => debounce?.cancel());

  Map<String, Object?> snapshot() => {
        ...ref.read(settingsProvider).toJson(),
        'selectedHome': ref.read(selectedHomeIdProvider),
        'dashboardLayout': ref.read(dashboardLayoutProvider.notifier).toJson(),
        'tileTravel': ref.read(tileTravelProvider.notifier).toJson(),
      };

  void save() {
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null || loadedFor != user.id) return;
    final data = snapshot();
    final encoded = jsonEncode(data);
    if (encoded == lastSaved) return;
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 700), () {
      lastSaved = encoded;
      ref.read(accountRepositoryProvider).savePreferences(data).catchError((_) {});
    });
  }

  // Język maili = język aplikacji (wybrany albo systemowy, jeśli wspierany).
  String? lastEmailLang;
  void syncEmailLanguage() {
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null || loadedFor != user.id) return;
    const supported = {'pl', 'en', 'de', 'uk'};
    final chosen = ref.read(settingsProvider).locale?.languageCode ??
        PlatformDispatcher.instance.locale.languageCode;
    final lang = supported.contains(chosen) ? chosen : 'pl';
    if (lang == lastEmailLang) return;
    lastEmailLang = lang;
    ref.read(accountRepositoryProvider).saveEmailLanguage(lang).catchError((_) {});
  }

  ref.listen<AsyncValue<UserProfile?>>(profileProvider, (_, next) {
    final profile = next.value;
    if (profile == null || loadedFor == profile.id) return;
    loadedFor = profile.id;
    final prefs = profile.preferences;
    if (prefs.isEmpty) {
      // Nowe konto: wygląd domyślny (tryb jasny, standardowa dostępność),
      // a nie to, co zostało na urządzeniu po poprzednim użytkowniku.
      // Język zostaje — użytkownik wybrał go już na ekranie logowania.
      final current = ref.read(settingsProvider);
      ref.read(dashboardLayoutProvider.notifier).applyJson(null);
      ref.read(tileTravelProvider.notifier).applyJson(null);
      ref.read(settingsProvider.notifier).applyJson({
        ...const AppSettings().toJson(),
        'locale': current.locale?.languageCode,
      });
      save();
      syncEmailLanguage();
      return;
    }
    ref.read(settingsProvider.notifier).applyJson(prefs);
    ref.read(dashboardLayoutProvider.notifier).applyJson(prefs['dashboardLayout']);
    ref.read(tileTravelProvider.notifier).applyJson(prefs['tileTravel']);
    final home = prefs['selectedHome'];
    if (home is String) ref.read(selectedHomeIdProvider.notifier).select(home);
    lastSaved = jsonEncode(snapshot());
    syncEmailLanguage();
  }, fireImmediately: true);

  ref.listen(settingsProvider, (_, _) {
    save();
    syncEmailLanguage();
  });
  ref.listen(selectedHomeIdProvider, (_, _) => save());
  ref.listen(dashboardLayoutProvider, (_, _) => save());
  ref.listen(tileTravelProvider, (_, _) => save());
  ref.listen(authUserIdProvider, (_, id) {
    if (id == null) {
      loadedFor = null; // wylogowanie: następne konto wczyta swoje
      lastEmailLang = null;
    }
  });
});
