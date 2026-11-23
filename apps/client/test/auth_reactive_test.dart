import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sviniarski_systems/core/auth/auth_repository.dart';
import 'package:sviniarski_systems/core/settings/app_settings.dart';
import 'package:sviniarski_systems/data/account_repository.dart';

void main() {
  test('profil wczytuje się po zalogowaniu, bez przeładowania aplikacji', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [sharedPrefsProvider.overrideWithValue(prefs)]);
    addTearDown(c.dispose);

    // Start na ekranie logowania — profil od razu „obserwowany”, jak w aplikacji.
    final sub = c.listen(profileProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);
    expect(c.read(authUserIdProvider), isNull);
    expect(sub.read().value, isNull);

    await c.read(authRepositoryProvider).signIn('anna@x.pl', 'haslo123');
    await Future<void>.delayed(Duration.zero);
    expect(c.read(authUserIdProvider), 'demo');
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(c.read(profileProvider).value?.email, 'anna@x.pl');

    await c.read(authRepositoryProvider).signOut();
    await Future<void>.delayed(Duration.zero);
    expect(c.read(authUserIdProvider), isNull);
  });
}
