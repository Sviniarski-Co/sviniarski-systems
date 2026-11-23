import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/auth/auth_repository.dart';
import '../core/settings/app_settings.dart';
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

  ref.listen<AsyncValue<UserProfile?>>(profileProvider, (_, next) {
    final profile = next.value;
    if (profile == null || loadedFor == profile.id) return;
    loadedFor = profile.id;
    final prefs = profile.preferences;
    if (prefs.isEmpty) {
      // Pierwsze logowanie: obecne ustawienia urządzenia stają się ustawieniami konta.
      save();
      return;
    }
    ref.read(settingsProvider.notifier).applyJson(prefs);
    final home = prefs['selectedHome'];
    if (home is String) ref.read(selectedHomeIdProvider.notifier).select(home);
    lastSaved = jsonEncode(snapshot());
  }, fireImmediately: true);

  ref.listen(settingsProvider, (_, _) => save());
  ref.listen(selectedHomeIdProvider, (_, _) => save());
  ref.listen(authRepositoryProvider.select((a) => a.currentUser?.id), (_, id) {
    if (id == null) loadedFor = null; // wylogowanie: następne konto wczyta swoje
  });
});
