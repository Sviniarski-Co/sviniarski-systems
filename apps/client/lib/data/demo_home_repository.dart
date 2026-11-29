import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import '../domain/activity.dart';
import '../domain/automation.dart';
import '../domain/charts.dart';
import '../domain/device.dart';
import '../domain/home.dart';
import '../domain/integration.dart';
import 'demo_charts.dart';
import 'home_repository.dart';
import 'hub_client.dart';

/// Tryb offline (bez Supabase): cały dom w pamięci. Służy do podglądu
/// aplikacji i testów; zachowuje się jak prawdziwy backend.
class DemoHomeRepository extends HomeRepository {
  static const homeId = 'demo-home';
  static const _userId = 'demo';

  var _home = const Home(id: homeId, name: 'Mój dom', role: HomeRole.owner);
  final _devices = <String, Device>{};
  final _rooms = <String, Room>{};
  final _scenes = <String, Scene>{};
  final _integrations = <IntegrationProvider, IntegrationInfo>{};
  final _events = <ActivityEvent>[];
  var _eventId = 0;

  /// Wpis historii — w trybie offline zapisuje go „baza w pamięci”.
  void _log(String kind, Map<String, Object?> payload, {String? deviceId, String? actor = _userId}) {
    _events.insert(
      0,
      ActivityEvent(
        id: ++_eventId,
        homeId: homeId,
        deviceId: deviceId,
        kind: kind,
        payload: payload,
        actorId: actor,
        createdAt: DateTime.now(),
      ),
    );
  }

  /// Tak jak wyzwalacz w bazie: tylko stany „tak/nie”, bez temperatur.
  void _logStateChanges(Device before, Device after) {
    for (final k in const ['on', 'closed', 'detected']) {
      final a = before.state[k];
      final b = after.state[k];
      if (a is bool && b is bool && a != b) {
        _log('state_changed', {'key': k, 'value': b, 'device': after.name, 'type': after.type.dbName},
            deviceId: after.id, actor: null);
      }
    }
  }
  final _changes = StreamController<void>.broadcast();
  final _rnd = Random();

  void _emit() => _changes.add(null);

  /// Strumień, który oddaje bieżący stan od razu i po każdej zmianie.
  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    await for (final _ in _changes.stream) {
      yield read();
    }
  }

  String _id() => '${DateTime.now().microsecondsSinceEpoch}${_rnd.nextInt(999)}';

  // ───────── Domy ─────────

  @override
  Stream<List<Home>> watchHomes() => _watch(() => [_home]);

  @override
  Stream<List<Member>> watchMembers(String homeId) => _watch(() => const [
        Member(userId: _userId, role: HomeRole.owner, email: 'demo@sviniarski.app', displayName: 'Demo'),
      ]);

  @override
  Future<void> renameHome(String homeId, String name) async {
    _home = Home(id: _home.id, name: name, role: _home.role);
    _emit();
  }

  @override
  Future<String> createInvite(String homeId, HomeRole role) async {
    const chars = 'ABCDEF0123456789';
    return List.generate(10, (_) => chars[_rnd.nextInt(chars.length)]).join();
  }

  @override
  Future<String> acceptInvite(String code) async => throw const InviteException();

  @override
  Future<void> setMemberRole(String homeId, String userId, HomeRole role) async {}

  @override
  Future<void> removeMember(String homeId, String userId) async {}

  // ───────── Urządzenia ─────────

  @override
  Stream<List<Device>> watchDevices() =>
      _watch(() => _devices.values.toList()..sort((a, b) => a.name.compareTo(b.name)));

  @override
  Future<void> send(Device device, DeviceCommand command, {Map<String, Object?> meta = const {}}) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final current = _devices[device.id];
    if (current == null) return;
    var next = current.applyOptimistic(command);
    // Symulacja bram, garaży i rolet sterowanych impulsem.
    final s = Map<String, Object?>.from(next.state);
    switch (command.kind) {
      case 'open_close' || 'step_by_step':
        if (s['closed'] is bool) s['closed'] = !(s['closed'] as bool);
        if (s['position'] is num) s['position'] = (s['position'] as num) > 0 ? 0 : 100;
      case 'open':
        if (s['closed'] is bool) s['closed'] = false;
      case 'close':
        if (s['closed'] is bool) s['closed'] = true;
    }
    next = next.copyWith(state: s);
    _devices[device.id] = next;
    // Sparowany czujnik otwarcia widzi to samo co brama.
    for (final sensor in _devices.values.toList()) {
      if (sensor.state['controlsId'] == current.externalId && next.closed != null && sensor.closed != next.closed) {
        final updated = sensor.copyWith(state: {...sensor.state, 'closed': next.closed});
        _devices[sensor.id] = updated;
        _logStateChanges(sensor, updated);
      }
    }
    _log('command', {...command.toJson(), ...meta, 'device': current.name, 'type': current.type.dbName},
        deviceId: current.id);
    _logStateChanges(current, next);
    _emit();
  }

  @override
  Future<ChartsData> fetchCharts(String deviceId, String range, {DateTime? end}) async {
    final d = _devices[deviceId];
    if (d == null) return ChartsData(range: range);
    return demoCharts(d, range, end ?? DateTime.now());
  }

  @override
  Future<void> updateDevice(Device device) async {
    final before = _devices[device.id];
    if (before != null && before.name != device.name) {
      _log('device_renamed', {'from': before.name, 'to': device.name, 'device': device.name},
          deviceId: device.id);
    }
    if (before != null && before.roomId != device.roomId) {
      _log('device_moved', {
        'device': device.name,
        'from': _rooms[before.roomId]?.name,
        'to': _rooms[device.roomId]?.name,
      }, deviceId: device.id);
    }
    _devices[device.id] = device;
    _emit();
  }

  @override
  Stream<List<ActivityEvent>> watchActivity(String homeId, {int days = 7}) => _watch(() {
        final cutoff = DateTime.now().subtract(Duration(days: days));
        return _events.where((e) => e.createdAt.isAfter(cutoff)).toList();
      });

  // ───────── Pokoje ─────────

  @override
  Stream<List<Room>> watchRooms() => _watch(() => _rooms.values.toList());

  @override
  Future<void> saveRoom(Room room) async {
    final id = room.id.isEmpty ? _id() : room.id;
    final before = _rooms[id];
    if (before == null) {
      _log('room_created', {'name': room.name});
    } else if (before.name != room.name) {
      _log('room_renamed', {'from': before.name, 'to': room.name});
    }
    _rooms[id] = Room(id: id, homeId: room.homeId, name: room.name, icon: room.icon, sortOrder: _rooms.length);
    _emit();
  }

  @override
  Future<void> deleteRoom(String roomId) async {
    final removed = _rooms.remove(roomId);
    if (removed != null) _log('room_deleted', {'name': removed.name});
    for (final d in _devices.values.where((d) => d.roomId == roomId).toList()) {
      _devices[d.id] = d.copyWith(clearRoom: true);
    }
    _emit();
  }

  // ───────── Sceny ─────────

  @override
  Stream<List<Scene>> watchScenes() => _watch(() => _scenes.values.toList());

  @override
  Future<void> saveScene(Scene scene) async {
    final id = scene.isNew ? _id() : scene.id;
    _log(scene.isNew ? 'scene_created' : 'scene_updated', {'name': scene.name});
    _scenes[id] = Scene(id: id, homeId: scene.homeId, name: scene.name, icon: scene.icon, actions: scene.actions);
    _emit();
  }

  @override
  Future<void> deleteScene(String sceneId) async {
    final removed = _scenes.remove(sceneId);
    if (removed != null) _log('scene_deleted', {'name': removed.name});
    _emit();
  }

  // ───────── Automatyzacje (offline: tylko zapis — wykonuje je Hub) ─────────

  final _automations = <String, Automation>{};

  @override
  Stream<List<Automation>> watchAutomations() => _watch(() => _automations.values.toList());

  @override
  Future<void> saveAutomation(Automation a) async {
    final id = a.isNew ? _id() : a.id;
    _automations[id] = Automation(
      id: id,
      homeId: a.homeId,
      name: a.name,
      enabled: a.enabled,
      trigger: a.trigger,
      conditions: a.conditions,
      actions: a.actions,
    );
    _emit();
  }

  @override
  Future<void> deleteAutomation(String automationId) async {
    _automations.remove(automationId);
    _emit();
  }

  @override
  Future<void> setAutomationEnabled(String automationId, bool enabled) async {
    final a = _automations[automationId];
    if (a != null) _automations[automationId] = a.copyWith(enabled: enabled);
    _emit();
  }

  @override
  Future<SceneRunResult> runScene(Scene scene, {String? client}) async {
    var failed = 0;
    for (final a in scene.actions) {
      final d = _devices[a.deviceId];
      if (d == null) {
        failed++;
        continue;
      }
      final next = d.applyOptimistic(a.command);
      _devices[d.id] = next;
      _logStateChanges(d, next);
    }
    _log('scene_run', {'scene': scene.id, 'name': scene.name, 'failed': failed, 'client': ?client});
    _emit();
    return SceneRunResult(total: scene.actions.length, failed: failed);
  }

  // ───────── Asystent ─────────

  /// W trybie offline nie ma Huba, więc i asystenta AI.
  @override
  Future<AssistantReply> askAssistant({
    required String homeId,
    required String locale,
    required List<({bool fromUser, String text})> messages,
  }) async =>
      throw HubException(503, 'ai_not_configured');

  // ───────── Integracje ─────────

  @override
  Stream<List<IntegrationInfo>> watchIntegrations() => _watch(() => _integrations.values.toList());

  void _addDevices(IntegrationProvider provider, String label) {
    _integrations[provider] = IntegrationInfo(
      provider: provider,
      homeId: homeId,
      status: IntegrationStatus.connected,
      accountLabel: label,
    );
    for (final d in _sampleDevices) {
      final id = '${provider.name}-${d.id}';
      _devices[id] = Device(
        id: id,
        homeId: homeId,
        provider: provider,
        externalId: d.externalId,
        name: d.name,
        type: d.type,
        capabilities: d.capabilities,
        state: d.state,
      );
    }
    _emit();
  }

  @override
  Future<int> connectSuplaToken(String homeId, String token) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!token.contains('.') || token.trim().length < 20) {
      throw HubException(400, 'invalid_token');
    }
    _addDevices(IntegrationProvider.supla, 'demo@supla.org');
    return _sampleDevices.length;
  }

  @override
  Future<int> connectDemo(String homeId) async {
    _addDevices(IntegrationProvider.demo, 'Sviniarski Demo');
    return _sampleDevices.length;
  }

  @override
  Future<Uri?> oauthUrl(IntegrationProvider provider,
          {required String homeId, required String redirect}) async =>
      null;

  @override
  Future<void> disconnect(String homeId, IntegrationProvider provider) async {
    _integrations.remove(provider);
    _devices.removeWhere((_, d) => d.provider == provider);
    _emit();
  }

  // Kamery działają tylko z serwerem (Hub i konto instalatora).
  @override
  Future<bool> isPlatformAdmin() async => false;

  @override
  Future<List<InstallerCamera>> imouCameras() async => const [];

  @override
  Future<int> assignImouCameras(String homeId, List<InstallerCamera> cameras) async => 0;

  @override
  Future<Uint8List> cameraSnapshot(String cameraDeviceId) async => throw HubException(501, 'snapshot_unsupported');

  @override
  Future<List<String>> cameraLive(String cameraDeviceId, {bool hd = false}) async => throw HubException(501, 'live_unsupported');

  @override
  Future<Map<String, dynamic>> completeImouOAuth(String homeId, String code) async => const {};

  @override
  Future<void> setDeviceCamera(String deviceId, String? cameraId) async {
    final d = _devices[deviceId];
    if (d != null) {
      _devices[deviceId] = cameraId == null ? d.copyWith(clearCamera: true) : d.copyWith(cameraId: cameraId);
      _emit();
    }
  }

  @override
  void dispose() => _changes.close();
}

const _sampleDevices = [
  Device(id: '1', provider: IntegrationProvider.demo, externalId: '101', name: 'Salon – światło', type: DeviceType.light, capabilities: {'on_off'}, state: {'on': true}),
  Device(id: '2', provider: IntegrationProvider.demo, externalId: '102', name: 'Kuchnia – ściemniacz', type: DeviceType.dimmer, capabilities: {'on_off', 'brightness'}, state: {'on': true, 'brightness': 60}),
  Device(id: '3', provider: IntegrationProvider.demo, externalId: '103', name: 'Sypialnia – roleta', type: DeviceType.rollerShutter, capabilities: {'position'}, state: {'position': 40}),
  Device(id: '4', provider: IntegrationProvider.demo, externalId: '104', name: 'Sypialnia – lampka', type: DeviceType.light, capabilities: {'on_off'}, state: {'on': false}),
  Device(id: '5', provider: IntegrationProvider.demo, externalId: '105', name: 'Ogród – termometr', type: DeviceType.thermometer, capabilities: {'temperature', 'humidity'}, state: {'temperature': 6.4, 'humidity': 81}),
  Device(id: '6', provider: IntegrationProvider.demo, externalId: '106', name: 'Brama wjazdowa', type: DeviceType.gate, capabilities: {'open_close', 'step'}, state: {'kind': 'gate', 'closed': true, 'hasSensor': true, 'sensorId': '111'}),
  // Czujnik otwarcia bramy — w aplikacji jest częścią kafelka bramy.
  Device(id: '11', provider: IntegrationProvider.demo, externalId: '111', name: 'Brama – czujnik', type: DeviceType.sensor, state: {'kind': 'gate', 'closed': true, 'controlsId': '106'}),
  Device(id: '9', provider: IntegrationProvider.demo, externalId: '109', name: 'Garaż', type: DeviceType.garageDoor, capabilities: {'open_close', 'step'}, state: {'kind': 'garage', 'closed': true, 'hasSensor': true}),
  Device(id: '10', provider: IntegrationProvider.demo, externalId: '110', name: 'Salon – taśma LED', type: DeviceType.rgbLight, capabilities: {'on_off', 'brightness', 'color'}, state: {'on': true, 'color': '#FF8800', 'colorBrightness': 80}),
  Device(id: '7', provider: IntegrationProvider.demo, externalId: '107', name: 'Biuro – gniazdko', type: DeviceType.socket, capabilities: {'on_off'}, state: {'on': false}),
  Device(id: '8', provider: IntegrationProvider.demo, externalId: '108', name: 'Licznik energii', type: DeviceType.energyMeter, capabilities: {'power', 'energy'}, state: {
    'power': 1240.0, 'energy': 15234.56, 'cost': 18281.47, 'pricePerUnit': 1.2, 'currency': 'PLN',
    'phases': [
      {'number': 1, 'voltage': 231.2, 'current': 2.31, 'frequency': 50.01, 'power': 520, 'powerReactive': 40, 'powerApparent': 534, 'powerFactor': 0.97, 'energy': 5123.4},
      {'number': 2, 'voltage': 229.8, 'current': 1.62, 'frequency': 50.01, 'power': 360, 'powerReactive': 22, 'powerApparent': 372, 'powerFactor': 0.96, 'energy': 4980.7},
      {'number': 3, 'voltage': 230.5, 'current': 1.6, 'frequency': 50.01, 'power': 360, 'powerReactive': 18, 'powerApparent': 369, 'powerFactor': 0.98, 'energy': 5130.46},
    ],
  }),
];
