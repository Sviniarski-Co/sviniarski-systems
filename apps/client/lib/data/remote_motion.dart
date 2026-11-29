import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/activity.dart';
import '../domain/device.dart';
import '../domain/home.dart';
import '../domain/motion.dart';
import '../features/history/activity_text.dart';
import 'home_context.dart';
import 'motion_state.dart';

/// Identyfikator tego okna aplikacji — nowy przy każdym uruchomieniu.
/// Wysyłany z poleceniem, żeby aplikacja, która je wysłała, nie powtarzała
/// animacji, a każda inna (także to samo konto na drugim urządzeniu) ją
/// pokazała.
final String appClientId = _randomId();

String _randomId() {
  final r = Random.secure();
  return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
}

/// Zdarzenie wysłała ta aplikacja (to okno, nie tylko to samo konto).
bool sentHere(ActivityEvent e, {String? client}) => e.str('client') == (client ?? appClientId);

/// Polecenia z innych aplikacji mają ruszyć bramę na kafelku od razu,
/// a nie dopiero po odczycie czujnika (co kilkanaście sekund — a zatrzymania
/// czujnik nie widzi wcale). Starsze zdarzenia niż [window] pomijamy.
const remoteMotionWindow = Duration(minutes: 2);

/// Nowe polecenia i sceny z innych aplikacji (najstarsze pierwsze).
/// Nic przy pierwszym wczytaniu ani po przełączeniu domu.
List<ActivityEvent> newRemoteMotionEvents(
  HomeActivity? before,
  HomeActivity after, {
  String? client,
  DateTime? now,
}) {
  if (before == null || before.homeId != after.homeId) return const [];
  final known = before.events.fold<int>(0, (m, e) => e.id > m ? e.id : m);
  final since = (now ?? DateTime.now()).subtract(remoteMotionWindow);
  return [
    for (final e in after.events)
      if (e.id > known &&
          (e.kind == 'command' || e.kind == 'scene_run') &&
          e.createdAt.isAfter(since) &&
          !sentHere(e, client: client))
        e,
  ].reversed.toList();
}

/// Ruch z jednego zdarzenia: [deviceId] → polecenie (i ruch pokazany przez
/// nadawcę, jeśli go przysłał).
typedef RemoteMove = ({String deviceId, DeviceCommand command, Map<String, Object?>? hint, DateTime at});

List<RemoteMove> remoteMovesOf(ActivityEvent e, List<Scene> scenes) {
  final hint = e.payload['motion'];
  // Czas startu ruchu z zegara Huba (przyjęcie polecenia), inaczej czas wpisu.
  final at = (hint is Map ? DateTime.tryParse('${hint['at']}')?.toLocal() : null) ?? e.createdAt;
  if (e.kind == 'command' && e.deviceId != null && e.str('kind') != null) {
    return [
      (
        deviceId: e.deviceId!,
        command: DeviceCommand.fromJson(Map<String, dynamic>.from(e.payload)),
        hint: hint is Map ? Map<String, Object?>.from(hint) : null,
        at: at,
      ),
    ];
  }
  if (e.kind == 'scene_run') {
    final scene = scenes.where((s) => s.id == e.str('scene')).firstOrNull;
    if (scene == null) return const [];
    return [for (final a in scene.actions) (deviceId: a.deviceId, command: a.command, hint: null, at: at)];
  }
  return const [];
}

/// Wywoływane w budowaniu powłoki aplikacji: polecenia z innych aplikacji
/// od razu ruszają (i zatrzymują) bramy, garaże i rolety na kafelkach.
void listenForRemoteMotion(WidgetRef ref) {
  ref.listen(scenesProvider, (_, _) {});
  ref.listen<AsyncValue<HomeActivity>>(activityProvider, (prev, next) {
    final after = next.value;
    if (after == null) return;
    final fresh = newRemoteMotionEvents(prev?.value, after);
    if (fresh.isEmpty) return;
    final devices = {for (final d in ref.read(homeDevicesProvider).value ?? const <Device>[]) d.id: d};
    final registry = ref.read(motionRegistryProvider);
    final times = ref.read(travelTimesProvider);
    final scenes = ref.read(scenesProvider);
    var changed = false;
    for (final e in fresh) {
      for (final move in remoteMovesOf(e, scenes)) {
        final d = devices[move.deviceId];
        if (d == null || !hasMotion(d.type)) continue;
        changed |= followMove(motionOf(registry, times, d), move, DateTime.now());
      }
    }
    if (changed) registry.changed();
  });
}

/// Pokazuje ruch z innej aplikacji: dokładnie ten, który pokazał nadawca
/// (pozycja, kierunek, czas startu z zegara Huba), a gdy go nie przysłał
/// (asystent, starsza wersja aplikacji) — przewidywany z samego polecenia.
bool followMove(Motion motion, RemoteMove move, DateTime now) {
  final hint = move.hint;
  final dir = (hint?['dir'] as num?)?.toInt();
  final from = (hint?['from'] as num?)?.toDouble();
  if (dir != null && from != null) {
    motion.follow(
      dir: dir,
      from: from,
      target: (hint?['target'] as num?)?.toDouble(),
      since: move.at,
      now: now,
    );
    return true;
  }
  return applyCommandToMotion(motion, move.command, now);
}
