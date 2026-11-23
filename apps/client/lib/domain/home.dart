import 'package:flutter/material.dart';

import 'device.dart';

enum HomeRole {
  owner,
  admin,
  member,
  guest,
  child;

  static HomeRole fromDb(String? v) =>
      values.firstWhere((r) => r.name == v, orElse: () => guest);

  /// Zarządzanie domem: pokoje, sceny, integracje, domownicy.
  bool get canManage => this == owner || this == admin;

  /// Sterowanie urządzeniami i uruchamianie scen.
  bool get canControl => this != guest;
}

@immutable
class Home {
  const Home({required this.id, required this.name, required this.role});
  final String id;
  final String name;
  final HomeRole role;
}

/// Ikony pokoi – w bazie zapisujemy klucz, nie kod ikony.
enum RoomIcon {
  living(Icons.weekend_outlined),
  kitchen(Icons.kitchen_outlined),
  bedroom(Icons.bed_outlined),
  bathroom(Icons.bathtub_outlined),
  office(Icons.computer_outlined),
  kids(Icons.child_care_outlined),
  garage(Icons.garage_outlined),
  garden(Icons.yard_outlined),
  hall(Icons.door_front_door_outlined),
  other(Icons.meeting_room_outlined);

  const RoomIcon(this.icon);
  final IconData icon;

  static RoomIcon fromDb(String? v) =>
      values.firstWhere((i) => i.name == v, orElse: () => other);
}

@immutable
class Room {
  const Room({
    required this.id,
    required this.homeId,
    required this.name,
    this.icon = RoomIcon.other,
    this.sortOrder = 0,
  });

  final String id;
  final String homeId;
  final String name;
  final RoomIcon icon;
  final int sortOrder;

  factory Room.fromJson(Map<String, dynamic> j) => Room(
        id: j['id'] as String,
        homeId: j['home_id'] as String,
        name: j['name'] as String,
        icon: RoomIcon.fromDb(j['icon'] as String?),
        sortOrder: (j['sort_order'] as num?)?.toInt() ?? 0,
      );

  Room copyWith({String? name, RoomIcon? icon}) => Room(
        id: id,
        homeId: homeId,
        name: name ?? this.name,
        icon: icon ?? this.icon,
        sortOrder: sortOrder,
      );
}

enum SceneIcon {
  night(Icons.bedtime_outlined),
  away(Icons.directions_walk),
  home(Icons.home_outlined),
  morning(Icons.wb_sunny_outlined),
  movie(Icons.movie_outlined),
  relax(Icons.spa_outlined),
  party(Icons.celebration_outlined),
  other(Icons.auto_awesome);

  const SceneIcon(this.icon);
  final IconData icon;

  static SceneIcon fromDb(String? v) =>
      values.firstWhere((i) => i.name == v, orElse: () => other);
}

@immutable
class SceneAction {
  const SceneAction({required this.deviceId, required this.command});
  final String deviceId;
  final DeviceCommand command;

  Map<String, Object?> toJson() => {'device_id': deviceId, 'command': command.toJson()};

  factory SceneAction.fromJson(Map<String, dynamic> j) => SceneAction(
        deviceId: j['device_id'] as String,
        command: DeviceCommand.fromJson(Map<String, dynamic>.from(j['command'] as Map)),
      );
}

@immutable
class Scene {
  const Scene({
    required this.id,
    required this.homeId,
    required this.name,
    this.icon = SceneIcon.other,
    this.actions = const [],
  });

  /// Pusty identyfikator = nowa, jeszcze niezapisana scena.
  final String id;
  final String homeId;
  final String name;
  final SceneIcon icon;
  final List<SceneAction> actions;

  bool get isNew => id.isEmpty;

  factory Scene.fromJson(Map<String, dynamic> j) => Scene(
        id: j['id'] as String,
        homeId: j['home_id'] as String,
        name: j['name'] as String,
        icon: SceneIcon.fromDb(j['icon'] as String?),
        actions: [
          for (final a in (j['actions'] as List? ?? const []))
            SceneAction.fromJson(Map<String, dynamic>.from(a as Map)),
        ],
      );
}

@immutable
class SceneRunResult {
  const SceneRunResult({required this.total, required this.failed});
  final int total;
  final int failed;
}

@immutable
class Member {
  const Member({
    required this.userId,
    required this.role,
    this.email,
    this.displayName,
    this.avatarUrl,
  });

  final String userId;
  final HomeRole role;
  final String? email;
  final String? displayName;
  final String? avatarUrl;

  String get label => (displayName?.isNotEmpty ?? false) ? displayName! : (email ?? '—');
}
