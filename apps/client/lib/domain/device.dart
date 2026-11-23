import 'package:flutter/foundation.dart';

import 'integration.dart';

/// Ujednolicony model urządzenia – niezależny od marki.
/// Hub tłumaczy kanały Supli i urządzenia eWeLink na ten model.
enum DeviceType {
  light,
  switchRelay,
  socket,
  dimmer,
  rollerShutter,
  gate,
  thermometer,
  humidity,
  energyMeter,
  sensor,
  other,
}

/// Możliwości urządzenia – UI buduje kontrolki na ich podstawie.
enum Capability { onOff, brightness, position, openClose, temperature, humidity, power, energy }

@immutable
class Device {
  const Device({
    required this.id,
    required this.provider,
    required this.externalId,
    required this.name,
    required this.type,
    required this.capabilities,
    this.roomId,
    this.online = true,
    this.state = const {},
  });

  final String id;
  final IntegrationProvider provider;
  final String externalId;
  final String name;
  final DeviceType type;
  final Set<Capability> capabilities;
  final String? roomId;
  final bool online;

  /// Np. {'on': true, 'brightness': 70, 'temperature': 21.5}
  final Map<String, Object?> state;
}
