import 'package:flutter_test/flutter_test.dart';
import 'package:sviniarski_systems/core/router.dart';
import 'package:sviniarski_systems/domain/device.dart';
import 'package:sviniarski_systems/domain/home.dart';
import 'package:sviniarski_systems/domain/integration.dart';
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
    expect(nav('pokaż urządzenia'), AppDestination.devices);
    expect(nav('urządzenia'), AppDestination.devices);
    expect(nav('ustawienia'), AppDestination.settings);
    expect(nav('ustawienia konta'), AppDestination.account);
    expect(nav('pokaż profil'), AppDestination.account);
  });

  test('polecenia dostępności', () {
    expect(IntentParser.parse('powiększ tekst'), isA<SettingIntent>());
    expect(IntentParser.parse('wysoki kontrast'), isA<SettingIntent>());
    expect(IntentParser.parse('tryb ciemny'), isA<SettingIntent>());
  });

  group('sterowanie urządzeniami', () {
    const devices = [
      Device(id: '1', provider: IntegrationProvider.supla, externalId: '1',
          name: 'Salon – światło', type: DeviceType.light),
      Device(id: '2', provider: IntegrationProvider.supla, externalId: '2',
          name: 'Sypialnia – roleta', type: DeviceType.rollerShutter),
      Device(id: '3', provider: IntegrationProvider.supla, externalId: '3',
          name: 'Brama wjazdowa', type: DeviceType.gate),
      Device(id: '4', provider: IntegrationProvider.supla, externalId: '4',
          name: 'Kuchnia – ściemniacz', type: DeviceType.dimmer),
    ];

    (String, String)? cmd(String s) => switch (IntentParser.parse(s, devices: devices)) {
          DeviceIntent(:final device, :final command) => (device.id, command.kind),
          _ => null,
        };

    test('odmiana polska', () {
      expect(cmd('włącz światło w salonie'), ('1', 'turn_on'));
      expect(cmd('wyłącz salon'), ('1', 'turn_off'));
      expect(cmd('otwórz bramę'), ('3', 'open_close'));
      expect(cmd('zamknij roletę w sypialni'), ('2', 'set_position'));
      expect(cmd('zgaś kuchnię'), ('4', 'turn_off'));
    });

    test('angielski', () {
      expect(cmd('turn off the salon light'), ('1', 'turn_off'));
    });

    test('bez dopasowania nie steruje', () {
      expect(cmd('włącz telewizor'), isNull);
      expect(IntentParser.parse('połącz Supla', devices: devices), isA<NavigateIntent>());
    });
  });

  group('sceny i pokoje', () {
    const scenes = [
      Scene(id: 's1', homeId: 'h', name: 'Dobranoc'),
      Scene(id: 's2', homeId: 'h', name: 'Wychodzę z domu'),
    ];
    const rooms = [
      Room(id: 'r1', homeId: 'h', name: 'Kuchnia'),
      Room(id: 'r2', homeId: 'h', name: 'Salon'),
    ];
    const devices = [
      Device(id: '1', provider: IntegrationProvider.demo, externalId: '1',
          name: 'Salon – światło', type: DeviceType.light),
    ];
    AssistantIntent p(String s) =>
        IntentParser.parse(s, devices: devices, scenes: scenes, rooms: rooms);

    test('uruchamianie scen', () {
      expect(p('uruchom scenę dobranoc'), isA<SceneIntent>());
      expect((p('włącz scenę wychodzę') as SceneIntent).scene.id, 's2');
      expect(p('Dobranoc'), isA<SceneIntent>());
    });

    test('pokoje', () {
      expect((p('pokaż kuchnię') as RoomIntent).room.id, 'r1');
      expect(p('przejdź do salonu'), isA<RoomIntent>());
    });

    test('urządzenie w pokoju nadal steruje urządzeniem', () {
      expect(p('włącz światło w salonie'), isA<DeviceIntent>());
    });

    test('lista scen bez dopasowania nazwy', () {
      expect(p('pokaż sceny'), isA<NavigateIntent>());
    });
  });

  test('zdania o urządzeniach nie zmieniają motywu ani nie nawigują (idą do AI)', () {
    expect(IntentParser.parse('Przyciemnij światło do 30%'), isA<UnknownIntent>());
    expect(IntentParser.parse('rozjaśnij trochę w salonie'), isA<UnknownIntent>());
    expect(IntentParser.parse('zgaś wszystkie światła w domu'), isA<UnknownIntent>());
    expect(IntentParser.parse('gdzie są urządzenia w kuchni'), isA<UnknownIntent>());
    expect(IntentParser.parse('make it brighter in here'), isA<UnknownIntent>());
  });

  test('motyw i tekst tylko z wyraźnym słowem', () {
    expect(IntentParser.parse('tryb jasny'), isA<SettingIntent>());
    expect(IntentParser.parse('ciemny motyw'), isA<SettingIntent>());
    expect(IntentParser.parse('większy tekst'), isA<SettingIntent>());
    expect(IntentParser.parse('dark mode'), isA<SettingIntent>());
  });

  test('nieznane polecenie', () {
    expect(IntentParser.parse('xyz'), isA<UnknownIntent>());
  });

  test('fromLocation', () {
    expect(AppDestination.fromLocation('/'), AppDestination.dashboard);
    expect(AppDestination.fromLocation('/advanced/integrations'), AppDestination.integrations);
    // Podstrony i zakładki wskazują właściwą pozycję menu głównego.
    expect(AppDestination.fromLocation('/advanced/scenes/abc').menuItem, AppDestination.advanced);
    expect(AppDestination.fromLocation('/advanced/automations/new'), AppDestination.automations);
    expect(AppDestination.fromLocation('/rooms/r1').menuItem, AppDestination.devices);
    expect(AppDestination.fromLocation('/devices/d1'), AppDestination.devices);
    expect(AppDestination.mainMenu.length, 5);
  });
}
