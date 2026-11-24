import 'package:flutter_test/flutter_test.dart';
import 'package:sviniarski_systems/domain/automation.dart';
import 'package:sviniarski_systems/domain/device.dart';
import 'package:sviniarski_systems/features/legal/terms_update.dart';

Device _dev(String type, Map<String, dynamic> state) => Device.fromJson({
      'id': 'd1',
      'home_id': 'h1',
      'integration_id': 'i1',
      'provider': 'demo',
      'external_id': 'x1',
      'name': 'X',
      'type': type,
      'online': true,
      'state': state,
    });

void main() {
  test('zapis i odczyt automatyzacji (format bazy)', () {
    final a = Automation.fromJson({
      'id': 'a1',
      'home_id': 'h1',
      'name': 'Wieczór',
      'enabled': true,
      'trigger': {'type': 'schedule', 'at': '22:00', 'days': [1, 5]},
      'conditions': [
        {'type': 'time_between', 'from': '18:00', 'to': '23:00'},
        {'type': 'device', 'device_id': 'g', 'key': 'closed', 'op': 'eq', 'value': true},
      ],
      'actions': [
        {'type': 'scene', 'scene_id': 's1'},
        {'type': 'device', 'device_id': 'd1', 'command': {'kind': 'turn_off'}},
        {'type': 'unknown'},
      ],
    })!;
    expect(a.trigger.kind, TriggerKind.schedule);
    expect(a.trigger.days, [1, 5]);
    expect(a.timeWindow?.from, '18:00');
    expect(a.actions.length, 2);
    expect(a.actions.last.toJson(), {'type': 'device', 'device_id': 'd1', 'command': {'kind': 'turn_off'}});

    // Zmiana okna czasowego zachowuje pozostałe warunki.
    final c = Automation.withTimeWindow(a.conditions, null);
    expect(c.length, 1);
    expect(c.single['type'], 'device');
  });

  test('zdarzenia do obserwowania zależą od urządzenia', () {
    expect(triggerOptionsFor(_dev('light', {'on': false})).map((o) => o.event), [TriggerEvent.turnsOn, TriggerEvent.turnsOff]);
    expect(triggerOptionsFor(_dev('gate', {'closed': true, 'hasSensor': true})).map((o) => o.event),
        [TriggerEvent.opens, TriggerEvent.closes]);
    expect(triggerOptionsFor(_dev('gate', {})), isEmpty); // brama bez czujnika
    expect(triggerOptionsFor(_dev('thermometer', {'temperature': 20})).first.needsNumber, isTrue);
    expect(triggerOptionsFor(_dev('sensor', {'detected': false})).first.event, TriggerEvent.detects);
  });

  test('prośba o akceptację nowego regulaminu', () {
    expect(termsNeedAcceptance(accepted: '2026-11-24', accountCreated: null, current: '2026-11-25'), isTrue);
    expect(termsNeedAcceptance(accepted: '2026-11-25', accountCreated: null, current: '2026-11-25'), isFalse);
    // Konto sprzed nowej wersji bez zapisanej zgody — pytamy.
    expect(termsNeedAcceptance(accepted: null, accountCreated: DateTime.utc(2026, 11, 20), current: '2026-11-25'), isTrue);
    // Nowe konto — zgoda przy zakładaniu.
    expect(termsNeedAcceptance(accepted: null, accountCreated: DateTime.utc(2026, 11, 26), current: '2026-11-25'), isFalse);
  });
}
