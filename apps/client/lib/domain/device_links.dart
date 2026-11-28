import 'device.dart';

/// Powiązania „urządzenie ↔ jego czujnik otwarcia” (konfiguracja w systemie,
/// np. w Supli: sterownik bramy ma sparowany kanał czujnika). Czujnik nie ma
/// wtedy własnego kafelka — jego stan i historia są częścią kafelka bramy.
class DeviceLinks {
  const DeviceLinks(this._sensors, this.merged);

  /// Id urządzenia → jego czujniki (główny pierwszy).
  final Map<String, List<Device>> _sensors;

  /// Id czujników schowanych w kafelku swojego urządzenia.
  final Set<String> merged;

  static const empty = DeviceLinks({}, {});

  List<Device> sensorsOf(String deviceId) => _sensors[deviceId] ?? const [];

  /// Id urządzenia i jego czujników — do historii kafelka.
  Set<String> idsOf(String deviceId) => {deviceId, for (final s in sensorsOf(deviceId)) s.id};

  /// Urządzenie z uzupełnionym stanem z czujnika (gdy samo go nie zna).
  Device withSensor(Device d) {
    final sensor = sensorsOf(d.id).firstOrNull;
    if (sensor == null || sensor.closed == null || d.closed != null) return d;
    return d.copyWith(state: {...d.state, 'closed': sensor.closed, 'hasSensor': true});
  }

  /// Lista do siatki kafelków: bez czujników połączonych z urządzeniem.
  List<Device> tiles(List<Device> devices) => [for (final d in devices) if (!merged.contains(d.id)) withSensor(d)];
}

const _controllers = {DeviceType.gate, DeviceType.garageDoor, DeviceType.rollerShutter, DeviceType.lock};

/// Łączy czujniki z urządzeniami w obrębie tego samego systemu i domu.
DeviceLinks linkDevices(Iterable<Device> devices) {
  final byKey = <String, Device>{for (final d in devices) _key(d, d.externalId): d};
  final sensors = <String, List<Device>>{};
  final merged = <String>{};

  void link(Device owner, Device sensor, {bool primary = false}) {
    if (sensor.id == owner.id || sensor.type != DeviceType.sensor) return;
    final list = sensors.putIfAbsent(owner.id, () => []);
    if (list.any((s) => s.id == sensor.id)) return;
    primary ? list.insert(0, sensor) : list.add(sensor);
    merged.add(sensor.id);
  }

  for (final d in devices) {
    if (!_controllers.contains(d.type)) continue;
    final main = d.sensorExternalId == null ? null : byKey[_key(d, d.sensorExternalId!)];
    if (main != null) link(d, main, primary: true);
    final partial = d.partialSensorExternalId == null ? null : byKey[_key(d, d.partialSensorExternalId!)];
    if (partial != null) link(d, partial);
  }
  for (final s in devices) {
    if (s.type != DeviceType.sensor || s.controlsExternalId == null) continue;
    final owner = byKey[_key(s, s.controlsExternalId!)];
    if (owner != null && _controllers.contains(owner.type)) link(owner, s);
  }
  return DeviceLinks(sensors, merged);
}

String _key(Device d, String externalId) => '${d.homeId}|${d.provider.name}|$externalId';
