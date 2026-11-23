import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/device.dart';
import 'home_repository.dart';

/// Stany „w locie”: po kliknięciu UI od razu pokazuje przewidywany stan,
/// a po kilku sekundach oddaje głos prawdziwemu stanowi z Huba.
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
  return base.whenData((list) => [for (final d in list) pending[d.id] ?? d]);
});

final deviceControlProvider = Provider<DeviceControl>(DeviceControl.new);

class DeviceControl {
  DeviceControl(this._ref);
  final Ref _ref;

  static const _holdOptimistic = Duration(seconds: 4);

  Future<void> send(Device device, DeviceCommand command) async {
    final pending = _ref.read(_pendingProvider.notifier);
    pending.put(device.applyOptimistic(command));
    try {
      await _ref.read(homeRepositoryProvider).send(device, command);
      Timer(_holdOptimistic, () => pending.remove(device.id));
    } catch (_) {
      pending.remove(device.id);
      rethrow;
    }
  }
}
