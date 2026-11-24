import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sviniarski_systems/core/auth/auth_repository.dart';
import 'package:sviniarski_systems/core/settings/app_settings.dart';
import 'package:sviniarski_systems/core/theme/app_theme.dart';
import 'package:sviniarski_systems/features/auth/account_step_pages.dart';
import 'package:sviniarski_systems/l10n/gen/app_localizations.dart';

/// Konto czekające na krok: połączenie platformy albo ustawienie hasła.
class _FakeAuth extends DemoAuthRepository {
  _FakeAuth(super.prefs, this.step);
  AccountStep? step;
  final passwords = <String>[];
  bool needCode = false;

  @override
  AccountStep? get accountStep => step;

  @override
  String? get sessionEmail => 'jan@example.com';

  @override
  Future<void> confirmLink(String password) async {
    passwords.add(password);
    if (password != 'Dobre-haslo1') throw const WrongLinkPasswordException();
    step = null;
    notifyListeners();
  }

  @override
  Future<void> createPassword(String password, {String? emailCode}) async {
    if (needCode && emailCode == null) throw const ReauthenticationNeededException();
    passwords.add(password);
    step = null;
  }
}

Future<_FakeAuth> _pump(WidgetTester tester, AccountStep step, Widget page) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final auth = _FakeAuth(prefs, step);
  tester.view.physicalSize = const Size(1200, 2200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      sharedPrefsProvider.overrideWithValue(prefs),
    ],
    child: MaterialApp(
      theme: AppTheme.light(const AppSettings()),
      locale: const Locale('pl'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: page,
    ),
  ));
  await tester.pumpAndSettle();
  return auth;
}

void main() {
  test('nazwy platform z identyfikatorów Supabase', () {
    expect(SocialProvider.labelOf('azure'), 'Microsoft');
    expect(SocialProvider.labelOf('facebook'), 'Facebook');
    expect(SocialProvider.labelOf('email'), 'E-mail');
  });

  testWidgets('połączenie Facebooka: złe hasło = komunikat, dobre = gotowe', (tester) async {
    final auth = await _pump(
      tester,
      const AccountStep(AccountStepKind.confirmLink, provider: 'facebook'),
      const LinkAccountPage(),
    );
    expect(find.text('Połącz logowanie przez Facebook'), findsOneWidget);
    expect(find.textContaining('jan@example.com'), findsOneWidget);

    final field = find.byType(TextField).last;
    await tester.enterText(field, 'zle');
    await tester.tap(find.text('Połącz i zaloguj'));
    await tester.pumpAndSettle();
    expect(find.text('Nieprawidłowe hasło.'), findsOneWidget);

    await tester.enterText(field, 'Dobre-haslo1');
    await tester.tap(find.text('Połącz i zaloguj'));
    await tester.pumpAndSettle();
    expect(auth.passwords, ['zle', 'Dobre-haslo1']);
    expect(auth.accountStep, isNull);
  });

  testWidgets('nowe konto: hasło min. 8 znaków, powtórzone, kod z e-maila gdy trzeba', (tester) async {
    final auth = await _pump(tester, const AccountStep(AccountStepKind.createPassword), const CreatePasswordPage());
    auth.needCode = true;
    final fields = find.byType(TextFormField);

    await tester.enterText(fields.at(0), 'krotkie');
    await tester.tap(find.text('Zapisz hasło i przejdź dalej'));
    await tester.pumpAndSettle();
    expect(find.text('Hasło musi mieć co najmniej 8 znaków'), findsOneWidget);

    await tester.enterText(fields.at(0), 'Nowe-haslo-123');
    await tester.enterText(fields.at(1), 'Inne-haslo-123');
    await tester.tap(find.text('Zapisz hasło i przejdź dalej'));
    await tester.pumpAndSettle();
    expect(find.text('Hasła się nie zgadzają'), findsOneWidget);

    await tester.enterText(fields.at(1), 'Nowe-haslo-123');
    await tester.tap(find.text('Zapisz hasło i przejdź dalej'));
    await tester.pumpAndSettle();
    // Sesja starsza niż doba: pojawia się pole na kod z e-maila.
    expect(find.text('Kod z e-maila'), findsOneWidget);
    expect(auth.passwords, isEmpty);

    await tester.enterText(find.byType(TextFormField).at(2), '123456');
    await tester.tap(find.text('Zapisz hasło i przejdź dalej'));
    await tester.pumpAndSettle();
    expect(auth.passwords, ['Nowe-haslo-123']);
  });
}
