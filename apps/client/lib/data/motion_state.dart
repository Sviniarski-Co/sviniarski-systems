import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/device.dart';
import '../domain/motion.dart';

/// Domyślny czas przejazdu, gdy użytkownik go nie ustawił.
int defaultTravelSeconds(DeviceType type) => switch (type) {
      DeviceType.garageDoor => 15,
      DeviceType.rollerShutter => 25,
      _ => 20,
    };

/// Czas otwierania (s) ustawiony dla urządzeń — należy do konta
/// (zapis razem z ustawieniami w profilu, preferences_sync.dart).
class TileTravelController extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() => const {};

  void set(String deviceId, int seconds) => state = {...state, deviceId: seconds.clamp(3, 120)};

  Map<String, Object?> toJson() => {...state};

  void applyJson(Object? json) {
    state = json is Map
        ? {
            for (final e in json.entries)
              if (e.key is String && e.value is num) e.key as String: (e.value as num).toInt().clamp(3, 120),
          }
        : const {};
  }
}

final tileTravelProvider = NotifierProvider<TileTravelController, Map<String, int>>(TileTravelController.new);

final motionRegistryProvider = Provider<MotionRegistry>((ref) {
  final r = MotionRegistry();
  ref.onDispose(r.dispose);
  return r;
});

/// Czy urządzenie ma „żywy” ruch na kafelku.
bool hasMotion(DeviceType t) =>
    t == DeviceType.gate || t == DeviceType.garageDoor || t == DeviceType.rollerShutter;

/// Ruch urządzenia z aktualnym czasem przejazdu.
Motion motionOf(MotionRegistry registry, Map<String, int> travel, Device d) =>
    registry.of(d.id, Duration(seconds: travel[d.id] ?? defaultTravelSeconds(d.type)));
