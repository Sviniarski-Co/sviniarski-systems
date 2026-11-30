import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sviniarski_systems/core/settings/app_settings.dart';
import 'package:sviniarski_systems/features/history/live_notice_host.dart';
import 'package:sviniarski_systems/l10n/gen/app_localizations.dart';

void main() {
  testWidgets('komunikat o nowej wersji ma przycisk „Pobierz” w zaokrąglonej karcie', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [sharedPrefsProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);

    var pressed = 0;
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: const Locale('pl'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: Stack(children: [LiveNoticeHost()])),
      ),
    ));

    container.read(liveNoticesProvider.notifier).show(LiveNotice.message(
          'Dostępna jest nowa wersja 0.2.0 (60)',
          icon: Icons.system_update_alt,
          actionLabel: 'Pobierz',
          onAction: () => pressed++,
          visibleFor: const Duration(seconds: 20),
        ));
    await tester.pumpAndSettle();

    expect(find.text('Dostępna jest nowa wersja 0.2.0 (60)'), findsOneWidget);
    // Po zwykłych 6 s komunikat wciąż jest — aktualizacja wisi dłużej.
    await tester.pump(const Duration(seconds: 7));
    expect(find.text('Pobierz'), findsOneWidget);

    await tester.tap(find.text('Pobierz'));
    await tester.pumpAndSettle();
    expect(pressed, 1);
    expect(container.read(liveNoticesProvider), isEmpty);
  });
}
