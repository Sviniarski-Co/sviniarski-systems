import 'package:flutter/foundation.dart';

import 'device.dart';

/// Automatyzacja „jeśli → to”. Wykonuje ją Hub (w chmurze), więc działa
/// także wtedy, gdy aplikacja jest zamknięta.
///
/// Format w bazie (tabela `automations`) — patrz migracja
/// 20261202000000_automations_account_deletion.sql.

enum TriggerKind { schedule, device }

@immutable
class AutomationTrigger {
  const AutomationTrigger.schedule({required this.at, this.days = const []})
      : kind = TriggerKind.schedule,
        deviceId = null,
        key = null,
        op = null,
        value = null;

  const AutomationTrigger.device({required String this.deviceId, required String this.key, required String this.op, required this.value})
      : kind = TriggerKind.device,
        at = '00:00',
        days = const [];

  final TriggerKind kind;

  /// Harmonogram: godzina „HH:MM” i dni tygodnia 1 (pon.) – 7 (niedz.); pusta lista = codziennie.
  final String at;
  final List<int> days;

  /// Urządzenie: klucz stanu, operator (eq/gt/lt) i wartość.
  final String? deviceId;
  final String? key;
  final String? op;
  final Object? value;

  static const timeZone = 'Europe/Warsaw';

  Map<String, dynamic> toJson() => switch (kind) {
        TriggerKind.schedule => {'type': 'schedule', 'at': at, 'days': days, 'tz': timeZone},
        TriggerKind.device => {'type': 'device', 'device_id': deviceId, 'key': key, 'op': op, 'value': value},
      };

  static AutomationTrigger? fromJson(Map<String, dynamic>? j) {
    if (j == null) return null;
    if (j['type'] == 'schedule' && j['at'] is String) {
      return AutomationTrigger.schedule(
        at: j['at'] as String,
        days: [for (final d in (j['days'] as List? ?? const [])) (d as num).toInt()],
      );
    }
    if (j['type'] == 'device' && j['device_id'] is String && j['key'] is String) {
      return AutomationTrigger.device(
        deviceId: j['device_id'] as String,
        key: j['key'] as String,
        op: j['op'] as String? ?? 'eq',
        value: j['value'],
      );
    }
    return null;
  }
}

@immutable
class AutomationAction {
  const AutomationAction.device(String this.deviceId, DeviceCommand this.command) : sceneId = null;
  const AutomationAction.scene(String this.sceneId)
      : deviceId = null,
        command = null;

  final String? deviceId;
  final DeviceCommand? command;
  final String? sceneId;

  Map<String, dynamic> toJson() => sceneId != null
      ? {'type': 'scene', 'scene_id': sceneId}
      : {'type': 'device', 'device_id': deviceId, 'command': command!.toJson()};

  static AutomationAction? fromJson(Map<String, dynamic> j) {
    if (j['type'] == 'scene' && j['scene_id'] is String) return AutomationAction.scene(j['scene_id'] as String);
    if (j['type'] == 'device' && j['device_id'] is String && j['command'] is Map) {
      return AutomationAction.device(
          j['device_id'] as String, DeviceCommand.fromJson(Map<String, dynamic>.from(j['command'] as Map)));
    }
    return null;
  }
}

/// Warunek „tylko w godzinach od–do”.
@immutable
class TimeWindow {
  const TimeWindow(this.from, this.to);
  final String from;
  final String to;
}

@immutable
class Automation {
  const Automation({
    required this.id,
    required this.homeId,
    required this.name,
    required this.trigger,
    this.enabled = true,
    this.conditions = const [],
    this.actions = const [],
    this.lastRunAt,
  });

  /// Pusty identyfikator = nowa, jeszcze niezapisana automatyzacja.
  final String id;
  final String homeId;
  final String name;
  final bool enabled;
  final AutomationTrigger trigger;

  /// Warunki w formacie bazy — aplikacja edytuje okno czasowe, inne zachowuje.
  final List<Map<String, dynamic>> conditions;
  final List<AutomationAction> actions;
  final DateTime? lastRunAt;

  bool get isNew => id.isEmpty;

  TimeWindow? get timeWindow {
    for (final c in conditions) {
      if (c['type'] == 'time_between' && c['from'] is String && c['to'] is String) {
        return TimeWindow(c['from'] as String, c['to'] as String);
      }
    }
    return null;
  }

  /// Warunki z podmienionym (albo usuniętym) oknem czasowym.
  static List<Map<String, dynamic>> withTimeWindow(List<Map<String, dynamic>> conditions, TimeWindow? w) => [
        for (final c in conditions)
          if (c['type'] != 'time_between') c,
        if (w != null) {'type': 'time_between', 'from': w.from, 'to': w.to, 'tz': AutomationTrigger.timeZone},
      ];

  Automation copyWith({bool? enabled}) => Automation(
        id: id,
        homeId: homeId,
        name: name,
        trigger: trigger,
        enabled: enabled ?? this.enabled,
        conditions: conditions,
        actions: actions,
        lastRunAt: lastRunAt,
      );

  static Automation? fromJson(Map<String, dynamic> j) {
    final trigger = AutomationTrigger.fromJson(j['trigger'] is Map ? Map<String, dynamic>.from(j['trigger'] as Map) : null);
    if (trigger == null) return null;
    return Automation(
      id: j['id'] as String,
      homeId: j['home_id'] as String,
      name: j['name'] as String? ?? '',
      enabled: j['enabled'] != false,
      trigger: trigger,
      conditions: [
        for (final c in (j['conditions'] as List? ?? const []))
          if (c is Map) Map<String, dynamic>.from(c),
      ],
      actions: [
        for (final a in (j['actions'] as List? ?? const []))
          if (a is Map) ?AutomationAction.fromJson(Map<String, dynamic>.from(a)),
      ],
      lastRunAt: j['last_run_at'] == null ? null : DateTime.tryParse(j['last_run_at'] as String)?.toLocal(),
    );
  }
}

/// Jak opisać zdarzenie urządzenia, które może uruchomić automatyzację.
enum TriggerEvent { turnsOn, turnsOff, opens, closes, detects, clears, above, below }

@immutable
class TriggerOption {
  const TriggerOption(this.event, this.key, this.op, [this.value]);
  final TriggerEvent event;
  final String key;
  final String op;

  /// Dla zdarzeń „powyżej/poniżej” wartość wpisuje użytkownik.
  final Object? value;

  bool get needsNumber => op == 'gt' || op == 'lt';

  bool matches(AutomationTrigger t) => t.key == key && t.op == op && (needsNumber || t.value == value);
}

/// Zdarzenia, które można obserwować dla danego urządzenia.
List<TriggerOption> triggerOptionsFor(Device d) {
  const onOff = [TriggerOption(TriggerEvent.turnsOn, 'on', 'eq', true), TriggerOption(TriggerEvent.turnsOff, 'on', 'eq', false)];
  List<TriggerOption> numeric(String key) =>
      [TriggerOption(TriggerEvent.above, key, 'gt'), TriggerOption(TriggerEvent.below, key, 'lt')];
  return switch (d.type) {
    DeviceType.light || DeviceType.switchRelay || DeviceType.socket || DeviceType.dimmer || DeviceType.rgbLight || DeviceType.thermostat =>
      onOff,
    DeviceType.gate || DeviceType.garageDoor || DeviceType.valve || DeviceType.rollerShutter when d.closed != null => const [
        TriggerOption(TriggerEvent.opens, 'closed', 'eq', false),
        TriggerOption(TriggerEvent.closes, 'closed', 'eq', true),
      ],
    DeviceType.thermometer => [...numeric('temperature'), if (d.humidity != null) ...numeric('humidity')],
    DeviceType.humidity => numeric('humidity'),
    DeviceType.energyMeter => numeric('power'),
    DeviceType.sensor when d.detected != null => const [
        TriggerOption(TriggerEvent.detects, 'detected', 'eq', true),
        TriggerOption(TriggerEvent.clears, 'detected', 'eq', false),
      ],
    DeviceType.sensor || DeviceType.counter when d.value != null => numeric('value'),
    _ => const [],
  };
}
