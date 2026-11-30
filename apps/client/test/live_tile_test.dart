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
        home: Scaffold(body: Center(child: child)),
      ),
    );

void main() {
  Widget sized(Device d, {double width = LiveTile.width}) =>
      SizedBox(width: width, height: LiveTile.height, child: LiveTile(device: d));

  final cases = {
    'gate': dev('gate', {'closed': true, 'hasSensor': true}),
    'garage_door': dev('garage_door', {'closed': false, 'hasSensor': true}),
    'roller_shutter': dev('roller_shutter', {'position': 40}, caps: ['step']),
    'light': dev('light', {'on': true}),
    'socket': dev('socket', {'on': false}),
    'switch': dev('switch', {'on': true}),
    'dimmer': dev('dimmer', {'on': true, 'brightness': 60}),
    'rgb_light': dev('rgb_light', {'on': true, 'color': '#FF8800', 'colorBrightness': 80}),
    'lock': dev('lock', {'closed': true, 'hasSensor': true}),
    'valve': dev('valve', {'closed': false}),
    'thermostat': dev('thermostat', {'on': true, 'temperature': 21.5}),
    'thermometer': dev('thermometer', {'temperature': 6.4, 'humidity': 81}),
    'humidity': dev('humidity', {'humidity': 55}),
    'energy_meter': dev('energy_meter', {'power': 1240.0, 'energy': 15234.5}),
    'counter': dev('counter', {'value': 12.5, 'unit': 'm³'}),
    'sensor': dev('sensor', {'kind': 'window', 'closed': false}),
    'camera': dev('camera', {}),
    'other': dev('other', {'raw': {'a': 1}}),
  };
  for (final e in cases.entries) {
    for (final width in [LiveTile.width, 150.0]) {
      testWidgets('kafelek ${e.key} mieści się w stałym rozmiarze (szer. $width)', (tester) async {
        await tester.pumpWidget(app(sized(e.value, width: width)));
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.text('Test ${e.key}'), findsOneWidget);
        expect(tester.getSize(find.byType(LiveTile)), Size(width, LiveTile.height));
      });
    }
  }

  testWidgets('brama: stan, procent i przycisk następnego kroku', (tester) async {
    await tester.pumpWidget(app(sized(cases['gate']!)));
    await tester.pump();
    expect(find.text('Zamknięte'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Otwórz'), findsOneWidget);
  });

  testWidgets('przełącznik z termometrem (np. grzejnik) pokazuje temperaturę', (tester) async {
    await tester.pumpWidget(app(sized(dev('switch', {'on': true, 'temperature': 22.4}))));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('22,4 °C'), findsOneWidget);
    expect(find.text('Włączone'), findsWidgets);
  });

  testWidgets('dotknięcie kafelka otwiera historię urządzenia', (tester) async {
    await tester.pumpWidget(app(sized(cases['gate']!)));
    await tester.pump();
    await tester.tap(find.text('Test gate'));
    await tester.pumpAndSettle();
    expect(find.text('Działania'), findsOneWidget);
    expect(find.text('Stany czujnika'), findsOneWidget);
  });
}
