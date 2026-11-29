import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sviniarski_systems/core/router.dart';
import 'package:sviniarski_systems/core/settings/app_settings.dart';
import 'package:sviniarski_systems/core/settings/startup_tab.dart';

Future<ProviderContainer> container([Map<String, Object> prefs = const {}]) async {
  SharedPreferences.setMockInitialValues(prefs);
  final p = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [sharedPrefsProvider.overrideWithValue(p)]);
  addTearDown(c.dispose);
  return c;
}

void main() {
  test('domyślnie: ostatnia karta, a bez historii Pulpit', () async {
    final c = await container();
    final s = c.read(startupTabProvider);
    expect(s.enabled, isTrue);
    expect(s.mode, StartupMode.last);
    expect(s.startPath, '/');
  });

  test('zapamiętuje kartę, także z podstron, i odtwarza po restarcie', () async {
    final c = await container();
    c.read(startupTabProvider.notifier).remember('/devices/abc');
    expect(c.read(startupTabProvider).startTab, AppDestination.devices);
    c.read(startupTabProvider.notifier).remember('/advanced/scenes/new');
    expect(c.read(startupTabProvider).startTab, AppDestination.scenes);
    // Strona konta nie jest kartą startową.
    c.read(startupTabProvider.notifier).remember('/account');
    expect(c.read(startupTabProvider).startTab, AppDestination.scenes);

    // „Restart”: nowy kontener z tymi samymi SharedPreferences.
    final p = await SharedPreferences.getInstance();
    final c2 = ProviderContainer(overrides: [sharedPrefsProvider.overrideWithValue(p)]);
    addTearDown(c2.dispose);
    expect(c2.read(startupTabProvider).startPath, AppDestination.scenes.path);
  });

  test('ulubiona karta wygrywa z ostatnią; wyłączone = Pulpit', () async {
    final c = await container({'lastTab': 'history'});
    final n = c.read(startupTabProvider.notifier);
    expect(c.read(startupTabProvider).startTab, AppDestination.history);
    n.setMode(StartupMode.favorite);
    n.setFavorite(AppDestination.rooms);
    expect(c.read(startupTabProvider).startTab, AppDestination.rooms);
    n.setEnabled(false);
    expect(c.read(startupTabProvider).startTab, AppDestination.dashboard);
  });

  test('nieznane wartości w pamięci nie psują startu', () async {
    final c = await container({'lastTab': 'nope', 'startupFavorite': 'account', 'startupMode': 'x'});
    final s = c.read(startupTabProvider);
    expect(s.lastTab, isNull);
    expect(s.favorite, AppDestination.dashboard);
    expect(s.startPath, '/');
  });
}
