import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sviniarski_systems/data/demo_home_repository.dart';
import 'package:sviniarski_systems/data/device_control.dart';
import 'package:sviniarski_systems/data/home_repository.dart';
import 'package:sviniarski_systems/data/motion_state.dart';
import 'package:sviniarski_systems/domain/activity.dart';
import 'package:sviniarski_systems/domain/device.dart';
import 'package:sviniarski_systems/domain/device_links.dart';
import 'package:sviniarski_systems/domain/integration.dart';
import 'package:sviniarski_systems/domain/motion.dart';
import 'package:sviniarski_systems/domain/travel_estimate.dart';
import 'package:sviniarski_systems/features/devices/device_history_sheet.dart';

Device dev(String id, DeviceType type, Map<String, Object?> state, {String? ext, String home = 'h'}) => Device(
      id: id,
      homeId: home,
      provider: IntegrationProvider.supla,
      externalId: ext ?? id,
      name: id,
      type: type,
      state: state,
    );

int _n = 0;
ActivityEvent ev(String kind, String device, DateTime at, [Map<String, Object?> payload = const {}]) => ActivityEvent(
      id: _n++,
      homeId: 'h',
      kind: kind,
      deviceId: device,
      createdAt: at,
      payload: payload,
      actorId: kind == 'command' ? 'u1' : null,
    );

/// Repozytorium, w którym każde polecenie „nie dochodzi” (brak połączenia).
/// Nic nie trafia do prawdziwych urządzeń.
class _OfflineRepo extends DemoHomeRepository {
  @override
  Future<void> send(Device device, DeviceCommand command, {Map<String, Object?> meta = const {}}) async =>
      throw Exception('offline');
}

void main() {
  group('czujnik otwarcia w kafelku urządzenia', () {
    test('sterownik wskazuje czujnik (Supla param2) → czujnik znika z siatki', () {
      final gate = dev('g', DeviceType.gate, {'sensorId': '55', 'closed': true, 'hasSensor': true}, ext: '1');
      final sensor = dev('s', DeviceType.sensor, {'kind': 'gate', 'closed': true}, ext: '55');
      final lamp = dev('l', DeviceType.light, {'on': true}, ext: '2');
      final links = linkDevices([gate, sensor, lamp]);
      expect(links.tiles([gate, sensor, lamp]).map((d) => d.id), ['g', 'l']);
      expect(links.idsOf('g'), {'g', 's'});
    });

    test('czujnik wskazuje sterownik (param1); stan czujnika uzupełnia bramę', () {
      final gate = dev('g', DeviceType.garageDoor, {}, ext: '1');
      final sensor = dev('s', DeviceType.sensor, {'closed': false, 'controlsId': '1'}, ext: '9');
      final links = linkDevices([gate, sensor]);
      final tile = links.tiles([gate, sensor]).single;
      expect(tile.closed, false);
      expect(tile.hasSensor, isTrue);
    });

    test('nie łączy między domami ani z czujnikiem bez powiązania', () {
      final gate = dev('g', DeviceType.gate, {'sensorId': '55'}, ext: '1');
      final other = dev('s', DeviceType.sensor, {'closed': true}, ext: '55', home: 'inny');
      final window = dev('w', DeviceType.sensor, {'kind': 'window', 'closed': true}, ext: '77');
      expect(linkDevices([gate, other, window]).merged, isEmpty);
    });
  });

  group('czas otwarcia z historii czujnika', () {
    final t0 = DateTime(2026, 11, 28, 10);
    DateTime at(int s) => t0.add(Duration(seconds: s));
    List<ActivityEvent> cycle(int start, int closeAfter) => [
          ev('command', 'g', at(start), {'kind': 'open_close'}),
          ev('state_changed', 'g', at(start + 2), {'key': 'closed', 'value': false}),
          ev('command', 'g', at(start + 60), {'kind': 'open_close'}),
          ev('state_changed', 'g', at(start + 60 + closeAfter), {'key': 'closed', 'value': true}),
        ];

    test('mediana z kilku zamknięć, z poprawką na odpytywanie czujnika', () {
      final events = [...cycle(0, 25), ...cycle(200, 30), ...cycle(400, 27)];
      final r = learnClosingTime(events, commandDeviceIds: {'g'}, pollLag: const Duration(seconds: 5))!;
      expect(r.closing, const Duration(seconds: 22));
      expect(r.samples, 3);
    });

    test('brak pomiaru, gdy nikt nie zamykał poleceniem', () {
      final events = [
        ev('state_changed', 'g', at(0), {'key': 'closed', 'value': false}),
        ev('state_changed', 'g', at(90), {'key': 'closed', 'value': true}),
      ];
      expect(learnClosingTime(events, commandDeviceIds: {'g'}), isNull);
    });

    test('brama i jej czujnik zgłaszają to samo — liczy się raz', () {
      final events = [
        ...cycle(0, 25),
        ev('state_changed', 's', at(86), {'key': 'closed', 'value': true}),
      ];
      final r = learnClosingTime(events, commandDeviceIds: {'g'}, pollLag: Duration.zero)!;
      expect(r.samples, 1);
      expect(r.closing, const Duration(seconds: 25));
    });

    test('kolejność źródeł: ręcznie → system → historia → domyślnie', () {
      final shutter = dev('r', DeviceType.rollerShutter, {'openingTimeMs': 25000, 'closingTimeMs': 23000});
      expect(travelTimesFor(shutter).source, TravelSource.system);
      expect(travelTimesFor(shutter).closing, const Duration(seconds: 23));
      expect(travelTimesFor(shutter, manual: 10).source, TravelSource.manual);
      final gate = dev('g', DeviceType.gate, {'closed': true, 'hasSensor': true});
      expect(travelTimesFor(gate).source, TravelSource.fallback);
      expect(travelTimesFor(gate, events: cycle(0, 30)).source, TravelSource.learned);
    });
  });

  group('nieudane polecenie nie zmienia stanu', () {
    test('otwieranie zostaje otwieraniem', () async {
      final container = ProviderContainer(overrides: [homeRepositoryProvider.overrideWithValue(_OfflineRepo())]);
      addTearDown(container.dispose);
      final gate = dev('g', DeviceType.gate, {'closed': true, 'hasSensor': true});
      final m = motionOf(container.read(motionRegistryProvider), container.read(travelTimesProvider), gate);
      final now = DateTime.now();
      m.observeGate(closed: true, now: now);
      m.step(now); // otwiera się
      expect(m.direction, 1);

      await expectLater(container.read(deviceControlProvider).send(gate, const DeviceCommand.openClose()), throwsException);
      expect(m.direction, 1, reason: 'po błędzie dalej „Otwiera się”, a nie stop / zamykanie');
      expect(m.nextStep(DateTime.now()), 0);
    });

    test('zatrzymana zostaje zatrzymana, z tym samym następnym krokiem', () async {
      final container = ProviderContainer(overrides: [homeRepositoryProvider.overrideWithValue(_OfflineRepo())]);
      addTearDown(container.dispose);
      final gate = dev('g', DeviceType.gate, {'closed': true, 'hasSensor': true});
      final m = motionOf(container.read(motionRegistryProvider), container.read(travelTimesProvider), gate);
      final t = DateTime.now().subtract(const Duration(seconds: 5));
      m.observeGate(closed: true, now: t);
      m.step(t);
      m.step(t.add(const Duration(seconds: 2))); // stop w połowie drogi
      final before = (m.openAt(DateTime.now()), m.nextStep(DateTime.now()));

      await expectLater(container.read(deviceControlProvider).send(gate, const DeviceCommand.openClose()), throwsException);
      expect((m.openAt(DateTime.now()), m.nextStep(DateTime.now())), before);
    });
  });

  test('różne czasy otwarcia i zamknięcia', () {
    final t0 = DateTime(2026);
    final m = Motion(travel: const Duration(seconds: 20), closing: const Duration(seconds: 10))
      ..observeGate(closed: false, now: t0);
    m.go(-1, t0);
    expect(m.openAt(t0.add(const Duration(seconds: 5))), closeTo(0.5, 1e-9));
  });

  test('historia kafelka: działania urządzenia i stany czujnika bez duplikatów', () {
    final t0 = DateTime(2026, 11, 28, 10);
    final events = [
      ev('state_changed', 's', t0.add(const Duration(seconds: 31)), {'key': 'closed', 'value': true}),
      ev('state_changed', 'g', t0.add(const Duration(seconds: 30)), {'key': 'closed', 'value': true}),
      ev('command', 'g', t0.add(const Duration(seconds: 10)), {'kind': 'open_close'}),
      ev('command', 'inne', t0.add(const Duration(seconds: 5)), {'kind': 'toggle'}),
      ev('state_changed', 'g', t0, {'key': 'closed', 'value': false}),
    ];
    final h = deviceHistory(events, 'g', {'s'});
    expect(h.actions, hasLength(1));
    final twice = deviceHistory([
      ev('command', 'g', t0.add(const Duration(seconds: 20)), {'kind': 'open_close'}),
      ev('command', 'g', t0, {'kind': 'open_close'}),
    ], 'g', {});
    expect(twice.actions, hasLength(2), reason: 'każdy impuls bramy to osobny wpis');
    expect(h.states.map((e) => e.payload['value']), [true, false]);
  });
}
