import 'package:flutter/material.dart';

import 'integration.dart';

/// Ujednolicony model urządzenia – niezależny od marki.
/// Hub tłumaczy kanały Supli i urządzenia eWeLink na ten model.
enum DeviceType {
  light('light', Icons.lightbulb_outline, Icons.lightbulb),
  switchRelay('switch', Icons.toggle_off_outlined, Icons.toggle_on),
  socket('socket', Icons.power_outlined, Icons.power),
  dimmer('dimmer', Icons.light_mode_outlined, Icons.light_mode),
  rollerShutter('roller_shutter', Icons.blinds_closed, Icons.blinds),
  gate('gate', Icons.garage_outlined, Icons.garage),
  thermometer('thermometer', Icons.thermostat_outlined, Icons.thermostat),
  humidity('humidity', Icons.water_drop_outlined, Icons.water_drop),
  energyMeter('energy_meter', Icons.bolt_outlined, Icons.bolt),
  sensor('sensor', Icons.sensors_outlined, Icons.sensors),
  other('other', Icons.devices_other_outlined, Icons.devices_other);

  const DeviceType(this.dbName, this.icon, this.activeIcon);
  final String dbName;
  final IconData icon;
  final IconData activeIcon;

  static DeviceType fromDb(String? v) =>
      values.firstWhere((t) => t.dbName == v, orElse: () => other);

  bool get isSwitchable =>
      this == light || this == switchRelay || this == socket || this == dimmer;
}

/// Polecenie dla urządzenia – ten sam kształt co `Command` w Hubie.
@immutable
class DeviceCommand {
  const DeviceCommand._(this.kind, [this.value]);

  const DeviceCommand.turnOn() : this._('turn_on');
  const DeviceCommand.turnOff() : this._('turn_off');
  const DeviceCommand.toggle() : this._('toggle');
  const DeviceCommand.setBrightness(int v) : this._('set_brightness', v);
  const DeviceCommand.setPosition(int v) : this._('set_position', v);
  const DeviceCommand.stop() : this._('stop');
  const DeviceCommand.openClose() : this._('open_close');

  final String kind;
  final int? value;

  Map<String, Object?> toJson() => {'kind': kind, 'value': ?value};

  factory DeviceCommand.fromJson(Map<String, dynamic> j) =>
      DeviceCommand._(j['kind'] as String, (j['value'] as num?)?.toInt());

  @override
  bool operator ==(Object other) =>
      other is DeviceCommand && other.kind == kind && other.value == value;

  @override
  int get hashCode => Object.hash(kind, value);
}

@immutable
class Device {
  const Device({
    required this.id,
    this.homeId = '',
    required this.provider,
    required this.externalId,
    required this.name,
    required this.type,
    this.capabilities = const {},
    this.roomId,
    this.isFavorite = false,
    this.online = true,
    this.state = const {},
  });

  final String id;
  final String homeId;
  final IntegrationProvider provider;
  final String externalId;
  final String name;
  final DeviceType type;
  final Set<String> capabilities;
  final String? roomId;
  final bool isFavorite;
  final bool online;

  /// Np. {'on': true, 'brightness': 70, 'position': 40, 'temperature': 21.5}
  final Map<String, Object?> state;

  bool get isOn => state['on'] == true;
  int? get brightness => (state['brightness'] as num?)?.round();
  int? get position => (state['position'] as num?)?.round();
  double? get temperature => (state['temperature'] as num?)?.toDouble();
  double? get humidity => (state['humidity'] as num?)?.toDouble();
  double? get power => (state['power'] as num?)?.toDouble();
  bool? get closed => state['closed'] as bool?;

  factory Device.fromJson(Map<String, dynamic> j) => Device(
        id: j['id'] as String,
        homeId: j['home_id'] as String? ?? '',
        provider: IntegrationProvider.values.byName(j['provider'] as String),
        externalId: j['external_id'] as String,
        name: j['name'] as String,
        type: DeviceType.fromDb(j['type'] as String?),
        capabilities: {...?(j['capabilities'] as List?)?.cast<String>()},
        roomId: j['room_id'] as String?,
        isFavorite: j['is_favorite'] as bool? ?? false,
        online: j['online'] as bool? ?? false,
        state: Map<String, Object?>.from(j['state'] as Map? ?? const {}),
      );

  Device copyWith({
    Map<String, Object?>? state,
    bool? online,
    String? name,
    String? roomId,
    bool clearRoom = false,
    bool? isFavorite,
  }) =>
      Device(
        id: id,
        homeId: homeId,
        provider: provider,
        externalId: externalId,
        name: name ?? this.name,
        type: type,
        capabilities: capabilities,
        roomId: clearRoom ? null : (roomId ?? this.roomId),
        isFavorite: isFavorite ?? this.isFavorite,
        online: online ?? this.online,
        state: state ?? this.state,
      );

  /// Przewidywany stan po poleceniu – aplikacja pokazuje go od razu,
  /// zanim Hub potwierdzi zmianę (optimistic update).
  Device applyOptimistic(DeviceCommand c) {
    final s = Map<String, Object?>.from(state);
    switch (c.kind) {
      case 'turn_on':
        s['on'] = true;
      case 'turn_off':
        s['on'] = false;
      case 'toggle':
        s['on'] = !isOn;
      case 'set_brightness':
        s['brightness'] = c.value;
        s['on'] = (c.value ?? 0) > 0;
      case 'set_position':
        s['position'] = c.value;
      case 'open_close':
        if (closed != null) s['closed'] = !closed!;
    }
    return copyWith(state: s);
  }
}
