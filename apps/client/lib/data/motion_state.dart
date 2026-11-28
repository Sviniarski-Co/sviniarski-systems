import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/device.dart';
import '../domain/activity.dart';
import '../domain/device_links.dart';
import '../domain/motion.dart';
import '../domain/travel_estimate.dart';
import '../features/history/activity_text.dart';
import 'device_control.dart';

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

  /// Powrót do czasu szacowanego automatycznie.
  void clear(String deviceId) => state = {...state}..remove(deviceId);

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

/// Czujniki połączone z urządzeniami (jeden kafelek na bramę z czujnikiem).
final deviceLinksProvider = Provider<DeviceLinks>(
  (ref) => linkDevices(ref.watch(visibleDevicesProvider).value ?? const []),
);

/// Czasy otwarcia / zamknięcia każdego urządzenia z ruchem, od najpewniejszego
/// źródła: ustawione ręcznie → konfiguracja systemu → zmierzone z historii
/// czujnika → domyślne dla typu.
final travelTimesProvider = Provider<Map<String, TravelTimes>>((ref) {
  final manual = ref.watch(tileTravelProvider);
  final devices = ref.watch(visibleDevicesProvider).value ?? const <Device>[];
  final links = ref.watch(deviceLinksProvider);
  final events = ref.watch(activityProvider).value?.events ?? const [];
  final out = <String, TravelTimes>{};
  for (final d in devices) {
    if (!hasMotion(d.type)) continue;
    out[d.id] = travelTimesFor(d, manual: manual[d.id], events: events, links: links);
  }
  return out;
});

TravelTimes travelTimesFor(Device d, {int? manual, Iterable<ActivityEvent> events = const [], DeviceLinks links = DeviceLinks.empty}) {
  if (manual != null) {
    final t = Duration(seconds: manual);
    return TravelTimes(t, t, TravelSource.manual);
  }
  final open = d.configuredOpening, close = d.configuredClosing;
  if (open != null || close != null) {
    return TravelTimes(open ?? close!, close ?? open!, TravelSource.system);
  }
  if (d.type.isGateLike) {
    final ids = links.idsOf(d.id);
    final learned = learnClosingTime(
      [for (final e in events) if (ids.contains(e.deviceId)) e],
      commandDeviceIds: {d.id},
    );
    if (learned != null) {
      return TravelTimes(learned.closing, learned.closing, TravelSource.learned, samples: learned.samples);
    }
  }
  final t = Duration(seconds: defaultTravelSeconds(d.type));
  return TravelTimes(t, t, TravelSource.fallback);
}

/// Ruch urządzenia z aktualnymi czasami przejazdu.
Motion motionOf(MotionRegistry registry, Map<String, TravelTimes> times, Device d) {
  final t = times[d.id] ?? travelTimesFor(d);
  return registry.of(d.id, t.opening, t.closing);
}
