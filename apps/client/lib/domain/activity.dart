import 'package:flutter/foundation.dart';

/// Rodzaj wpisu w historii domu.
enum ActivityCategory {
  /// Ktoś coś zrobił: polecenie dla urządzenia, uruchomienie sceny.
  action,

  /// Urządzenie zmieniło stan: otwarte/zamknięte, włączone/wyłączone,
  /// wykryto/brak, połączenie.
  state,

  /// Zmiana ustawień: pokoje, sceny, nazwy, domownicy, integracje.
  change,
}

/// Jeden wpis historii (tabela `events`). Wpisy zapisuje wyłącznie baza
/// i Hub — aplikacja tylko je czyta.
@immutable
class ActivityEvent {
  const ActivityEvent({
    required this.id,
    required this.homeId,
    required this.kind,
    required this.createdAt,
    this.deviceId,
    this.payload = const {},
    this.actorId,
  });

  final int id;
  final String homeId;
  final String? deviceId;
  final String kind;
  final Map<String, Object?> payload;

  /// Kto to zrobił; null = system (np. odczyt czujnika).
  final String? actorId;
  final DateTime createdAt;

  static const _actions = {'command', 'scene_run', 'automation_run'};
  static const _people = {'member_joined', 'member_removed', 'member_role_changed', 'invite_created'};

  /// Zdarzenie dotyczy domowników (zakładka „Użytkownicy” w Historii),
  /// a nie urządzeń, pokoi i scen (zakładka „Urządzenia”).
  bool get isAboutPeople => _people.contains(kind);

  /// Osoba sama opuściła dom (a nie została usunięta przez administratora).
  bool get isSelfLeave => kind == 'member_removed' && actorId != null && actorId == str('user');
  static const _states = {'state_changed', 'online_changed'};

  ActivityCategory get category => _actions.contains(kind)
      ? ActivityCategory.action
      : _states.contains(kind)
          ? ActivityCategory.state
          : ActivityCategory.change;

  String? str(String key) => payload[key]?.toString();

  /// Ta sama akcja tej samej osoby na tym samym urządzeniu (np. kilka
  /// ruchów suwakiem) — w historii i powiadomieniach liczy się jako jedna.
  bool sameBurstAs(ActivityEvent other) =>
      kind == 'command' &&
      other.kind == 'command' &&
      actorId != null &&
      actorId == other.actorId &&
      deviceId == other.deviceId &&
      payload['kind'] == other.payload['kind'] &&
      createdAt.difference(other.createdAt).abs() <= burstWindow;

  static const burstWindow = Duration(seconds: 60);

  factory ActivityEvent.fromJson(Map<String, dynamic> j) => ActivityEvent(
        id: (j['id'] as num).toInt(),
        homeId: j['home_id'] as String,
        deviceId: j['device_id'] as String?,
        kind: j['kind'] as String,
        payload: Map<String, Object?>.from(j['payload'] as Map? ?? const {}),
        actorId: j['actor'] as String?,
        createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
      );
}

/// Historia jednego domu. Id domu pozwala odróżnić „przyszły nowe wpisy”
/// od „przełączono się na inny dom”.
@immutable
class HomeActivity {
  const HomeActivity(this.homeId, this.events);
  final String? homeId;

  /// Najnowsze pierwsze.
  final List<ActivityEvent> events;
}

/// Seria tych samych akcji (np. 10 ruchów suwakiem w kilka sekund) zostaje
/// zwinięta do ostatniej — z ostateczną wartością. Lista: najnowsze pierwsze.
List<ActivityEvent> collapseBursts(List<ActivityEvent> newestFirst) {
  final out = <ActivityEvent>[];
  for (final e in newestFirst) {
    if (out.isNotEmpty && out.last.sameBurstAs(e) &&
        out.last.createdAt.difference(e.createdAt) <= ActivityEvent.burstWindow) {
      continue; // starszy element serii — zostaje najnowszy
    }
    out.add(e);
  }
  return out;
}
