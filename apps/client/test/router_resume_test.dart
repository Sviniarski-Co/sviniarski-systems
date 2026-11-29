import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sviniarski_systems/core/auth/auth_repository.dart';
import 'package:sviniarski_systems/core/router.dart';
import 'package:sviniarski_systems/core/settings/app_settings.dart';
import 'package:sviniarski_systems/core/theme/app_theme.dart';
import 'package:sviniarski_systems/features/auth/account_step_pages.dart';
import 'package:sviniarski_systems/l10n/gen/app_localizations.dart';

/// Jak Supabase po starcie: sesja jest, ale najpierw (2FA i) sprawdzenie konta.
/// Dane wyłącznie demo — żadne prawdziwe urządzenie nie jest używane.
class _FakeAuth extends DemoAuthRepository {
  _FakeAuth(super.prefs, {this.secondFactor = false});

  bool secondFactor;
  bool checking = true;
  bool signedOut = false;

  @override
  bool get needsSecondFactor => !signedOut && secondFactor;

  @override
  AccountStep? get accountStep =>
      !signedOut && !secondFactor && checking ? const AccountStep(AccountStepKind.checking) : null;

  @override
  AppUser? get currentUser => signedOut || secondFactor || checking
      ? null
      : const AppUser(id: 'demo', email: 'jan@example.com');

  void update(VoidCallback change) {
    change();
    notifyListeners();
  }
}

typedef _App = ({_FakeAuth auth, GoRouter router, SharedPreferences prefs});

Future<_App> _start(WidgetTester tester, Map<String, Object> saved, {bool secondFactor = false}) async {
  SharedPreferences.setMockInitialValues(saved);
  final prefs = await SharedPreferences.getInstance();
  final auth = _FakeAuth(prefs, secondFactor: secondFactor);
  addTearDown(auth.dispose);
  tester.view.physicalSize = const Size(1200, 2200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(overrides: [
    authRepositoryProvider.overrideWithValue(auth),
    sharedPrefsProvider.overrideWithValue(prefs),
  ]);
  addTearDown(container.dispose);
  final router = container.read(routerProvider);

  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(
      routerConfig: router,
      theme: AppTheme.light(const AppSettings()),
      locale: const Locale('pl'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  ));
  await _settle(tester);
  return (auth: auth, router: router, prefs: prefs);
}

/// Bez pumpAndSettle: ekran sprawdzania konta ma kręcące się kółko.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

String _path(_App app) => app.router.state.uri.toString();

void main() {
  testWidgets('po sprawdzeniu konta wraca ostatnia karta i nie jest nadpisana', (tester) async {
    final app = await _start(tester, {'lastTab': 'history'});
    expect(_path(app), AccountStepPage.checkingPath);

    app.auth.update(() => app.auth.checking = false);
    await _settle(tester);
    expect(_path(app), '/history');
    expect(app.prefs.getString('lastTab'), 'history');
  });

  testWidgets('kod 2FA i sprawdzenie konta po kolei też wracają na ostatnią kartę', (tester) async {
    final app = await _start(tester, {'lastTab': 'history'}, secondFactor: true);
    expect(_path(app), '/2fa');

    app.auth.update(() => app.auth.secondFactor = false);
    await _settle(tester);
    expect(_path(app), AccountStepPage.checkingPath);

    app.auth.update(() => app.auth.checking = false);
    await _settle(tester);
    expect(_path(app), '/history');
    expect(app.prefs.getString('lastTab'), 'history');
  });

  testWidgets('wyłączona karta startowa: Pulpit', (tester) async {
    final app = await _start(tester, {'lastTab': 'history', 'startupEnabled': false});
    app.auth.update(() => app.auth.checking = false);
    await _settle(tester);
    expect(_path(app), '/');
  });

  testWidgets('tryb ulubionej karty: ulubiona, nie ostatnia', (tester) async {
    final app = await _start(
      tester,
      {'lastTab': 'history', 'startupMode': 'favorite', 'startupFavorite': 'settings'},
    );
    app.auth.update(() => app.auth.checking = false);
    await _settle(tester);
    expect(_path(app), '/settings');
  });

  testWidgets('wylogowanie w trakcie kroku: logowanie, a potem karta startowa', (tester) async {
    final app = await _start(tester, {'lastTab': 'history'});
    expect(_path(app), AccountStepPage.checkingPath);

    app.auth.update(() => app.auth.signedOut = true);
    await _settle(tester);
    expect(_path(app), '/login');

    app.auth.update(() {
      app.auth.signedOut = false;
      app.auth.checking = false;
    });
    await _settle(tester);
    expect(_path(app), '/history');
  });
}
