import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/auth/auth_repository.dart';
import '../domain/device.dart';
import '../domain/home.dart';
import 'home_repository.dart';
import 'motion_state.dart';

/// Urządzenia ze wszystkich domów użytkownika, prosto z repozytorium.
final devicesProvider = StreamProvider<List<Device>>((ref) {
  ref.watch(authUserIdProvider);
  return ref.watch(homeRepositoryProvider).watchDevices();
});

/// Stany „w locie”: po kliknięciu UI od razu pokazuje przewidywany stan,
/// a po kilku sekundach oddaje głos prawdziwemu stanowi z bazy.
final _pendingProvider =
    NotifierProvider<_PendingNotifier, Map<String, Device>>(_PendingNotifier.new);

class _PendingNotifier extends Notifier<Map<String, Device>> {
  @override
  Map<String, Device> build() => const {};

  void put(Device d) => state = {...state, d.id: d};
  void remove(String id) => state = {...state}..remove(id);
}

/// Urządzenia widoczne w UI (stan z bazy + zmiany optymistyczne).
final visibleDevicesProvider = Provider<AsyncValue<List<Device>>>((ref) {
  final base = ref.watch(devicesProvider);
  final pending = ref.watch(_pendingProvider);
  return base.whenData((list) => [
        for (final d in list)
          if (!d.isHiddenChannel) pending[d.id] ?? d,
      ]);
});

final deviceControlProvider = Provider<DeviceControl>(DeviceControl.new);

class DeviceControl {
  DeviceControl(this._ref);
  final Ref _ref;

  static const _holdOptimistic = Duration(seconds: 4);

  HomeRepository get _repo => _ref.read(homeRepositoryProvider);

  Future<void> _optimistic(Device next, Future<void> Function() action) async {
    final pending = _ref.read(_pendingProvider.notifier);
    pending.put(next);
    try {
      await action();
      Timer(_holdOptimistic, () => pending.remove(next.id));
    } catch (_) {
      pending.remove(next.id);
      rethrow;
    }
  }

  Future<void> send(Device device, DeviceCommand command) async {
    // Polecenie nie doszło → wracamy dokładnie do stanu sprzed kliknięcia
    // (np. „Otwiera się” zostaje „Otwiera się”, a nie zmienia się w „Zamyka”).
    final motion = hasMotion(device.type)
        ? motionOf(_ref.read(motionRegistryProvider), _ref.read(travelTimesProvider), device)
        : null;
    final before = motion?.snapshot();
    _animate(device, command);
    try {
      await _send(device, command);
    } catch (_) {
      if (motion != null && before != null) {
        motion.restore(before);
        _ref.read(motionRegistryProvider).changed();
      }
      rethrow;
    }
  }

  /// Przewidywany ruch bramy / rolety (kafelek animuje się od razu).
  void _animate(Device d, DeviceCommand c) {
    if (!hasMotion(d.type)) return;
    final m = motionOf(_ref.read(motionRegistryProvider), _ref.read(travelTimesProvider), d);
    final now = DateTime.now();
    switch (c.kind) {
      case 'open_close' || 'step_by_step':
        m.step(now);
      case 'open' || 'up_or_stop':
        m.movingAt(now) && c.kind == 'up_or_stop' ? m.go(0, now) : m.go(1, now);
      case 'close' || 'down_or_stop':
        m.movingAt(now) && c.kind == 'down_or_stop' ? m.go(0, now) : m.go(-1, now);
      case 'stop':
        m.go(0, now);
      case 'set_position':
        m.goTo((c.value ?? 0) / 100, now);
      default:
        return;
    }
    _ref.read(motionRegistryProvider).changed();
  }

  Future<void> _send(Device device, DeviceCommand command) {
    final next = device.applyOptimistic(command);
    // Bez przewidywanej zmiany (np. impuls bramy) nie zakładamy nakładki –
    // inaczej zasłoniłaby prawdziwy stan z czujnika na kilka sekund.
    if (mapEquals(next.state, device.state)) return _repo.send(device, command);
    return _optimistic(next, () => _repo.send(device, command));
  }

  Future<void> setFavorite(Device device, bool favorite) {
    final next = device.copyWith(isFavorite: favorite);
    return _optimistic(next, () => _repo.updateDevice(next));
  }

  Future<void> moveToRoom(Device device, String? roomId) {
    final next = roomId == null ? device.copyWith(clearRoom: true) : device.copyWith(roomId: roomId);
    return _optimistic(next, () => _repo.updateDevice(next));
  }

  Future<void> rename(Device device, String name) {
    final next = device.copyWith(name: name);
    return _optimistic(next, () => _repo.updateDevice(next));
  }

  /// Uruchamia scenę i od razu pokazuje przewidywany efekt na kafelkach.
  Future<SceneRunResult> runScene(Scene scene, List<Device> devices) async {
    final pending = _ref.read(_pendingProvider.notifier);
    final byId = {for (final d in devices) d.id: d};
    final touched = <String>[];
    for (final a in scene.actions) {
      final d = byId[a.deviceId];
      if (d == null) continue;
      final next = d.applyOptimistic(a.command);
      byId[d.id] = next;
      pending.put(next);
      touched.add(d.id);
    }
    try {
      return await _repo.runScene(scene);
    } finally {
      Timer(_holdOptimistic, () => touched.forEach(pending.remove));
    }
  }
}
