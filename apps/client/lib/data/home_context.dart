import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/auth/auth_repository.dart';
import '../core/settings/app_settings.dart';
import '../domain/automation.dart';
import '../domain/device.dart';
import '../domain/home.dart';
import '../domain/integration.dart';
import 'device_control.dart';
import 'home_repository.dart';

/// Wszystkie strumienie odświeżają się przy zmianie zalogowanego użytkownika.
String? _user(Ref ref) =>
    ref.watch(authUserIdProvider);

final homesProvider = StreamProvider<List<Home>>((ref) {
  _user(ref);
  return ref.watch(homeRepositoryProvider).watchHomes();
});

/// Wybrany dom (zapamiętany na urządzeniu). Domyślnie pierwszy,
/// w którym użytkownik jest właścicielem.
final selectedHomeIdProvider =
    NotifierProvider<SelectedHomeController, String?>(SelectedHomeController.new);

class SelectedHomeController extends Notifier<String?> {
  static const _key = 'selectedHome';

  @override
  String? build() => ref.read(sharedPrefsProvider).getString(_key);

  void select(String homeId) {
    state = homeId;
    ref.read(sharedPrefsProvider).setString(_key, homeId);
  }
}

final currentHomeProvider = Provider<Home?>((ref) {
  final homes = ref.watch(homesProvider).value ?? const <Home>[];
  if (homes.isEmpty) return null;
  final selected = ref.watch(selectedHomeIdProvider);
  return homes.where((h) => h.id == selected).firstOrNull ??
      homes.where((h) => h.role == HomeRole.owner).firstOrNull ??
      homes.first;
});

final _allRoomsProvider = StreamProvider<List<Room>>((ref) {
  _user(ref);
  return ref.watch(homeRepositoryProvider).watchRooms();
});

final _allScenesProvider = StreamProvider<List<Scene>>((ref) {
  _user(ref);
  return ref.watch(homeRepositoryProvider).watchScenes();
});

final _allAutomationsProvider = StreamProvider<List<Automation>>((ref) {
  _user(ref);
  return ref.watch(homeRepositoryProvider).watchAutomations();
});

final _allIntegrationsProvider = StreamProvider<List<IntegrationInfo>>((ref) {
  _user(ref);
  return ref.watch(homeRepositoryProvider).watchIntegrations();
});

String? _homeId(Ref ref) => ref.watch(currentHomeProvider)?.id;

/// Urządzenia bieżącego domu (ze zmianami optymistycznymi).
final homeDevicesProvider = Provider<AsyncValue<List<Device>>>((ref) {
  final id = _homeId(ref);
  return ref.watch(visibleDevicesProvider).whenData(
        (list) => [for (final d in list) if (d.homeId == id || d.homeId.isEmpty) d],
      );
});

final roomsProvider = Provider<List<Room>>((ref) {
  final id = _homeId(ref);
  final all = ref.watch(_allRoomsProvider).value ?? const [];
  return [for (final r in all) if (r.homeId == id) r]
    ..sort((a, b) => a.sortOrder != b.sortOrder
        ? a.sortOrder.compareTo(b.sortOrder)
        : a.name.compareTo(b.name));
});

/// Automatyzacje bieżącego domu.
final automationsProvider = Provider<List<Automation>>((ref) {
  final id = _homeId(ref);
  final all = ref.watch(_allAutomationsProvider).value ?? const [];
  return [for (final a in all) if (a.homeId == id) a];
});

final scenesProvider = Provider<List<Scene>>((ref) {
  final id = _homeId(ref);
  final all = ref.watch(_allScenesProvider).value ?? const [];
  return [for (final s in all) if (s.homeId == id) s];
});

final integrationsProvider = Provider<Map<IntegrationProvider, IntegrationInfo>>((ref) {
  final id = _homeId(ref);
  final all = ref.watch(_allIntegrationsProvider).value ?? const [];
  return {
    for (final p in IntegrationProvider.values)
      p: all.firstWhere(
        (i) => i.provider == p && i.homeId == id,
        orElse: () => IntegrationInfo(provider: p, homeId: id ?? ''),
      ),
  };
});

final membersProvider = StreamProvider<List<Member>>((ref) {
  final id = _homeId(ref);
  if (id == null) return Stream.value(const []);
  return ref.watch(homeRepositoryProvider).watchMembers(id);
});

/// Rola w bieżącym domu (null, dopóki dane się ładują).
final currentRoleProvider = Provider<HomeRole?>((ref) => ref.watch(currentHomeProvider)?.role);
