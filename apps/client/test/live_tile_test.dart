import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sviniarski_systems/core/settings/app_settings.dart';
import 'package:sviniarski_systems/core/theme/app_theme.dart';
import 'package:sviniarski_systems/data/demo_home_repository.dart';
import 'package:sviniarski_systems/data/home_repository.dart';
import 'package:sviniarski_systems/domain/device.dart';
import 'package:sviniarski_systems/features/devices/live_tile.dart';
import 'package:sviniarski_systems/l10n/gen/app_localizations.dart';

Device dev(String type, Map<String, dynamic> state, {List<String> caps = const []}) => Device.fromJson({
      'id': type,
      'home_id': 'h',
      'provider': 'supla',
      'external_id': type,
      'name': 'Test $type',
      'type': type,
      'online': true,
      'capabilities': caps,
      'state': state,
    });

Widget app(Widget child) => ProviderScope(
      overrides: [homeRepositoryProvider.overrideWithValue(DemoHomeRepository())],
      child: MaterialApp(
        theme: AppTheme.light(const AppSettings()),
        locale: const Locale('pl'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: Center(child: SizedBox(width: 200, child: child))),
      ),
    );

void main() {
  final cases = {
    'gate': dev('gate', {'closed': true, 'hasSensor': true}),
    'garage_door': dev('garage_door', {'closed': false, 'hasSensor': true}),
    'roller_shutter': dev('roller_shutter', {'position': 40}, caps: ['step']),
    'light': dev('light', {'on': true}),
    'socket': dev('socket', {'on': false}),
    'dimmer': dev('dimmer', {'on': true, 'brightness': 60}),
    'rgb_light': dev('rgb_light', {'on': true, 'color': '#FF8800', 'colorBrightness': 80}),
  };
  for (final e in cases.entries) {
    testWidgets('żywy kafelek renderuje się: ${e.key}', (tester) async {
      await tester.pumpWidget(app(LiveTile(device: e.value)));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Test ${e.key}'), findsOneWidget);
    });
  }

  testWidgets('w trybie wypełnienia (Pulpit) też się renderuje', (tester) async {
    await tester.pumpWidget(app(SizedBox(height: 156, child: LiveTile(device: cases['dimmer']!, fill: true))));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('brama: stan i podpowiedź następnego kroku', (tester) async {
    await tester.pumpWidget(app(LiveTile(device: cases['gate']!)));
    await tester.pump();
    expect(find.text('Zamknięte'), findsOneWidget);
    expect(find.text('↑ w górę'), findsOneWidget);
  });
}
