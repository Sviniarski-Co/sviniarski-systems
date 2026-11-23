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

  static const _actions = {'command', 'scene_run'};
  static const _states = {'state_changed', 'online_changed'};

  ActivityCategory get category => _actions.contains(kind)
      ? ActivityCategory.action
      : _states.contains(kind)
          ? ActivityCategory.state
          : ActivityCategory.change;

  String? str(String key) => payload[key]?.toString();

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
