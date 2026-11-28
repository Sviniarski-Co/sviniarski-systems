import 'package:flutter/material.dart';

import 'integration.dart';

/// Ujednolicony model urządzenia – niezależny od marki.
/// Hub tłumaczy kanały Supli i urządzenia eWeLink na ten model.
enum DeviceType {
  light('light', Icons.lightbulb_outline, Icons.lightbulb),
  switchRelay('switch', Icons.toggle_off_outlined, Icons.toggle_on),
  socket('socket', Icons.power_outlined, Icons.power),
  dimmer('dimmer', Icons.light_mode_outlined, Icons.light_mode),
  rgbLight('rgb_light', Icons.palette_outlined, Icons.palette),
  rollerShutter('roller_shutter', Icons.blinds_closed, Icons.blinds),
  gate('gate', Icons.fence_outlined, Icons.fence),
  garageDoor('garage_door', Icons.garage_outlined, Icons.garage),
  lock('lock', Icons.lock_outline, Icons.lock_open),
  valve('valve', Icons.water_outlined, Icons.water),
  thermostat('thermostat', Icons.device_thermostat_outlined, Icons.device_thermostat),
  thermometer('thermometer', Icons.thermostat_outlined, Icons.thermostat),
  humidity('humidity', Icons.water_drop_outlined, Icons.water_drop),
  energyMeter('energy_meter', Icons.bolt_outlined, Icons.bolt),
  counter('counter', Icons.speed_outlined, Icons.speed),
  sensor('sensor', Icons.sensors_outlined, Icons.sensors),
  camera('camera', Icons.videocam_outlined, Icons.videocam),
  other('other', Icons.devices_other_outlined, Icons.devices_other);

  const DeviceType(this.dbName, this.icon, this.activeIcon);
  final String dbName;
  final IconData icon;
  final IconData activeIcon;

  static DeviceType fromDb(String? v) =>
      values.firstWhere((t) => t.dbName == v, orElse: () => other);

  bool get isSwitchable =>
      this == light ||
      this == switchRelay ||
      this == socket ||
      this == dimmer ||
      this == rgbLight ||
      this == thermostat;

  /// Bramy i garaże sterowane impulsem („jak dzwonek”).
  bool get isGateLike => this == gate || this == garageDoor;

  /// Urządzenia z historią odczytów (wykresy).
  bool get hasHistory =>
      this == energyMeter || this == counter || this == thermometer || this == humidity || this == sensor;
}

/// Polecenie dla urządzenia – ten sam kształt co `Command` w Hubie.
@immutable
class DeviceCommand {
  const DeviceCommand._(this.kind, [this.value, this.color]);

  const DeviceCommand.turnOn() : this._('turn_on');
  const DeviceCommand.turnOff() : this._('turn_off');
  const DeviceCommand.toggle() : this._('toggle');
  const DeviceCommand.setBrightness(int v) : this._('set_brightness', v);
  const DeviceCommand.setPosition(int v) : this._('set_position', v);
  const DeviceCommand.stop() : this._('stop');
  const DeviceCommand.open() : this._('open');
  const DeviceCommand.close() : this._('close');

  /// Impuls bramy/garażu: otwórz → stop → zamknij → stop.
  const DeviceCommand.openClose() : this._('open_close');

  /// Roleta „jednym przyciskiem”: jedź → stop → jedź w drugą stronę → stop.
  const DeviceCommand.stepByStep() : this._('step_by_step');
  const DeviceCommand.upOrStop() : this._('up_or_stop');
  const DeviceCommand.downOrStop() : this._('down_or_stop');

  /// Kolor "#RRGGBB" i jasność koloru 0–100.
  const DeviceCommand.setColor(String color, [int brightness = 100])
      : this._('set_color', brightness, color);

  final String kind;
  final int? value;
  final String? color;

  Map<String, Object?> toJson() => {'kind': kind, 'value': ?value, 'color': ?color};

  factory DeviceCommand.fromJson(Map<String, dynamic> j) => DeviceCommand._(
        j['kind'] as String,
        (j['value'] as num?)?.toInt(),
        j['color'] as String?,
      );

  @override
  bool operator ==(Object other) =>
      other is DeviceCommand && other.kind == kind && other.value == value && other.color == color;

  @override
  int get hashCode => Object.hash(kind, value, color);
}

/// Jedna faza licznika energii.
@immutable
class MeterPhase {
  const MeterPhase(this.data);
  final Map<String, Object?> data;

  double? _d(String k) => (data[k] as num?)?.toDouble();
  int get number => (data['number'] as num?)?.toInt() ?? 0;
  double? get voltage => _d('voltage');
  double? get current => _d('current');
  double? get frequency => _d('frequency');
  double? get power => _d('power');
  double? get powerReactive => _d('powerReactive');
  double? get powerApparent => _d('powerApparent');
  double? get powerFactor => _d('powerFactor');
  double? get phaseAngle => _d('phaseAngle');
  double? get energy => _d('energy');
  double? get energyReverse => _d('energyReverse');
  double? get energyReactive => _d('energyReactive');
  double? get energyReactiveReverse => _d('energyReactiveReverse');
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
    this.cameraId,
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

  /// Kamera podglądu (np. brama → kamera na wjazd).
  final String? cameraId;

  /// Np. {'on': true, 'brightness': 70, 'position': 40, 'temperature': 21.5}
  final Map<String, Object?> state;

  double? _d(String k) => (state[k] as num?)?.toDouble();

  bool get isOn => state['on'] == true;
  int? get brightness => (state['brightness'] as num?)?.round();
  int? get position => (state['position'] as num?)?.round();
  double? get temperature => _d('temperature');
  double? get humidity => _d('humidity');
  double? get power => _d('power');
  bool? get closed => state['closed'] as bool?;

  /// Rodzaj urządzenia / czujnika (np. 'garage', 'window', 'gas').
  String? get kind => state['kind'] as String?;

  /// Kanały bez sterowania, których nie pokazujemy na liście urządzeń —
  /// np. przyciski Supli (Action Trigger), które same uruchamiają akcje.
  bool get isHiddenChannel => kind == 'action_trigger';
  String? get unit => state['unit'] as String?;
  double? get value => _d('value');
  bool get hasSensor => state['hasSensor'] == true;
  bool? get partiallyClosed => state['partiallyClosed'] as bool?;
  bool get calibrating => state['calibrating'] == true;

  /// Powiązany czujnik otwarcia (external_id kanału w tym samym systemie).
  String? get sensorExternalId => state['sensorId']?.toString();

  /// Czujnik częściowego otwarcia bramy (external_id).
  String? get partialSensorExternalId => state['partialSensorId']?.toString();

  /// Czujnik: urządzenie, do którego należy (external_id sterownika).
  String? get controlsExternalId => state['controlsId']?.toString();

  /// Czasy pełnego otwarcia / zamknięcia z konfiguracji systemu (np. rolety Supli).
  Duration? get configuredOpening => _ms('openingTimeMs');
  Duration? get configuredClosing => _ms('closingTimeMs');
  Duration? _ms(String k) {
    final v = (state[k] as num?)?.toInt();
    return v == null || v <= 0 ? null : Duration(milliseconds: v);
  }
  bool? get detected => state['detected'] as bool?;

  // RGB
  String? get color => state['color'] as String?;
  int? get colorBrightness => (state['colorBrightness'] as num?)?.round();

  // Liczniki
  double? get energy => _d('energy');
  double? get energyReverse => _d('energyReverse');
  double? get cost => _d('cost');
  double? get pricePerUnit => _d('pricePerUnit');
  String? get currency => state['currency'] as String?;
  double? get counterValue => _d('counter');
  List<MeterPhase> get phases => [
        for (final p in (state['phases'] as List? ?? const []))
          if (p is Map) MeterPhase(Map<String, Object?>.from(p)),
      ];

  /// Surowy stan nieznanych funkcji – pokazujemy go, zamiast gubić dane.
  Map<String, Object?> get raw => Map<String, Object?>.from(state['raw'] as Map? ?? const {});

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
        cameraId: j['camera_id'] as String?,
      );

  Device copyWith({
    Map<String, Object?>? state,
    bool? online,
    String? name,
    String? roomId,
    bool clearRoom = false,
    bool? isFavorite,
    String? cameraId,
    bool clearCamera = false,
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
        cameraId: clearCamera ? null : (cameraId ?? this.cameraId),
      );

  /// Przewidywany stan po poleceniu – aplikacja pokazuje go od razu,
  /// zanim Hub potwierdzi zmianę (optimistic update).
  /// Bram, garaży i rolet sterowanych impulsem nie przewidujemy –
  /// prawdę pokaże czujnik.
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
      case 'set_color':
        s['color'] = c.color;
        s['colorBrightness'] = c.value;
        s['on'] = true;
    }
    return copyWith(state: s);
  }
}
