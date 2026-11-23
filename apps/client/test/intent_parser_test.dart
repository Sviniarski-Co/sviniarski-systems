import 'package:flutter_test/flutter_test.dart';
import 'package:sviniarski_systems/core/router.dart';
import 'package:sviniarski_systems/features/assistant/assistant_controller.dart';

void main() {
  AppDestination? nav(String s) => switch (IntentParser.parse(s)) {
        NavigateIntent(:final destination) => destination,
        _ => null,
      };

  test('nawigacja do integracji', () {
    expect(nav('Połącz Supla'), AppDestination.integrations);
    expect(nav('connect eWeLink'), AppDestination.integrations);
    expect(nav('підключити Supla'), AppDestination.integrations);
  });

  test('nawigacja do innych sekcji', () {
    expect(nav('pokaż pokoje'), AppDestination.rooms);
    expect(nav('gdzie są urządzenia'), AppDestination.devices);
    expect(nav('ustawienia'), AppDestination.settings);
  });

  test('polecenia dostępności', () {
    expect(IntentParser.parse('powiększ tekst'), isA<SettingIntent>());
    expect(IntentParser.parse('wysoki kontrast'), isA<SettingIntent>());
    expect(IntentParser.parse('tryb ciemny'), isA<SettingIntent>());
  });

  test('nieznane polecenie', () {
    expect(IntentParser.parse('xyz'), isA<UnknownIntent>());
  });

  test('fromLocation', () {
    expect(AppDestination.fromLocation('/'), AppDestination.dashboard);
    expect(AppDestination.fromLocation('/integrations'),
        AppDestination.integrations);
  });
}
