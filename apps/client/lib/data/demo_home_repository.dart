import 'dart:async';

import '../domain/device.dart';
import '../domain/integration.dart';
import 'home_repository.dart';
import 'hub_client.dart';

/// Tryb demo: dom w pamięci. Po „połączeniu” Supli dowolnym tokenem
/// pojawiają się przykładowe urządzenia, które reagują na polecenia.
class DemoHomeRepository extends HomeRepository {
  final _devices = <String, Device>{};
  final _integrations = <IntegrationProvider, IntegrationInfo>{};
  final _devicesCtrl = StreamController<List<Device>>.broadcast();
  final _integrationsCtrl = StreamController<List<IntegrationInfo>>.broadcast();

  List<Device> get _deviceList =>
      _devices.values.toList()..sort((a, b) => a.name.compareTo(b.name));

  void _emit() {
    _devicesCtrl.add(_deviceList);
    _integrationsCtrl.add(_integrations.values.toList());
  }

  Stream<T> _withInitial<T>(T initial, Stream<T> stream) async* {
    yield initial;
    yield* stream;
  }

  @override
  Stream<List<Device>> watchDevices() =>
      _withInitial(_deviceList, _devicesCtrl.stream);

  @override
  Stream<List<IntegrationInfo>> watchIntegrations() =>
      _withInitial(_integrations.values.toList(), _integrationsCtrl.stream);

  @override
  Future<void> send(Device device, DeviceCommand command) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final current = _devices[device.id];
    if (current == null) return;
    _devices[device.id] = current.applyOptimistic(command);
    _emit();
  }

  @override
  Future<int> connectSuplaToken(String token) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!token.contains('.') || token.trim().length < 20) {
      throw HubException(400, 'invalid_token');
    }
    _integrations[IntegrationProvider.supla] = const IntegrationInfo(
      provider: IntegrationProvider.supla,
      status: IntegrationStatus.connected,
      accountLabel: 'demo@supla.org',
    );
    for (final d in _sampleSuplaDevices) {
      _devices[d.id] = d;
    }
    _emit();
    return _sampleSuplaDevices.length;
  }

  @override
  Future<Uri?> oauthUrl(IntegrationProvider provider, {required String redirect}) async =>
      null;

  @override
  Future<void> disconnect(IntegrationProvider provider) async {
    _integrations.remove(provider);
    _devices.removeWhere((_, d) => d.provider == provider);
    _emit();
  }

  @override
  void dispose() {
    _devicesCtrl.close();
    _integrationsCtrl.close();
  }
}

const _sampleSuplaDevices = [
  Device(
    id: 'demo-1',
    provider: IntegrationProvider.supla,
    externalId: '101',
    name: 'Salon – światło',
    type: DeviceType.light,
    capabilities: {'on_off'},
    isFavorite: true,
    state: {'on': true},
  ),
  Device(
    id: 'demo-2',
    provider: IntegrationProvider.supla,
    externalId: '102',
    name: 'Kuchnia – ściemniacz',
    type: DeviceType.dimmer,
    capabilities: {'on_off', 'brightness'},
    state: {'on': true, 'brightness': 60},
  ),
  Device(
    id: 'demo-3',
    provider: IntegrationProvider.supla,
    externalId: '103',
    name: 'Sypialnia – roleta',
    type: DeviceType.rollerShutter,
    capabilities: {'position'},
    isFavorite: true,
    state: {'position': 40},
  ),
  Device(
    id: 'demo-4',
    provider: IntegrationProvider.supla,
    externalId: '104',
    name: 'Ogród – termometr',
    type: DeviceType.thermometer,
    capabilities: {'temperature', 'humidity'},
    state: {'temperature': 6.4, 'humidity': 81},
  ),
  Device(
    id: 'demo-5',
    provider: IntegrationProvider.supla,
    externalId: '105',
    name: 'Brama wjazdowa',
    type: DeviceType.gate,
    capabilities: {'open_close'},
    state: {'closed': true},
  ),
  Device(
    id: 'demo-6',
    provider: IntegrationProvider.supla,
    externalId: '106',
    name: 'Biuro – gniazdko',
    type: DeviceType.socket,
    capabilities: {'on_off'},
    state: {'on': false},
  ),
  Device(
    id: 'demo-7',
    provider: IntegrationProvider.supla,
    externalId: '107',
    name: 'Licznik energii',
    type: DeviceType.energyMeter,
    capabilities: {'power', 'energy'},
    online: true,
    state: {'power': 1240.0},
  ),
];
