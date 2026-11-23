import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../core/auth/auth_repository.dart';
import '../core/config.dart';
import '../domain/device.dart';
import '../domain/home.dart';
import '../domain/integration.dart';
import 'demo_home_repository.dart';
import 'hub_client.dart';

class InviteException implements Exception {
  const InviteException();
}

/// Punkt historii: wartość klucza (np. 'power') w przedziale czasu.
class HistoryPoint {
  const HistoryPoint({
    required this.time,
    required this.key,
    required this.avg,
    required this.min,
    required this.max,
    required this.last,
  });
  final DateTime time;
  final String key;
  final double avg;
  final double min;
  final double max;
  final double last;
}

/// Akcja do wykonania w aplikacji (urządzenia i sceny wykonuje Hub).
sealed class AssistantClientAction {
  const AssistantClientAction();

  static AssistantClientAction? fromJson(Map<String, dynamic> j) => switch (j['type']) {
        'navigate' => AssistantNavigate(j['screen'] as String, roomId: j['roomId'] as String?),
        'setting' => AssistantSetting(j['name'] as String, value: j['value'] as bool?),
        _ => null,
      };
}

class AssistantNavigate extends AssistantClientAction {
  const AssistantNavigate(this.screen, {this.roomId});
  final String screen;
  final String? roomId;
}

class AssistantSetting extends AssistantClientAction {
  const AssistantSetting(this.name, {this.value});
  final String name;
  final bool? value;
}

/// Akcja, którą Hub faktycznie wykonał (urządzenie lub scena).
class AssistantDone {
  const AssistantDone({required this.name, this.command});
  final String name;

  /// null = uruchomiona scena.
  final DeviceCommand? command;
}

class AssistantReply {
  const AssistantReply({
    required this.reply,
    this.actions = const [],
    this.done = const [],
    this.executed = 0,
    this.failed = 0,
    this.denied = 0,
  });

  final String reply;
  final List<AssistantClientAction> actions;
  final List<AssistantDone> done;
  final int executed;
  final int failed;
  final int denied;
}

/// Wszystko, co aplikacja wie o domu: urządzenia, pokoje, sceny,
/// integracje i domownicy. Strumienie zwracają dane ze wszystkich domów
/// użytkownika (RLS w bazie i tak ogranicza je do jego domów) —
/// filtrowanie po bieżącym domu robią providery w `home_context.dart`.
abstract class HomeRepository {
  // Domy i domownicy
  Stream<List<Home>> watchHomes();
  Stream<List<Member>> watchMembers(String homeId);
  Future<void> renameHome(String homeId, String name);
  Future<String> createInvite(String homeId, HomeRole role);
  /// Zwraca id domu, do którego dołączono. Rzuca [InviteException].
  Future<String> acceptInvite(String code);
  Future<void> setMemberRole(String homeId, String userId, HomeRole role);
  Future<void> removeMember(String homeId, String userId);

  // Urządzenia
  Stream<List<Device>> watchDevices();
  Future<void> send(Device device, DeviceCommand command);
  Future<void> updateDevice(Device device);

  /// Historia odczytów zagregowana w przedziały [bucketMinutes].
  Future<List<HistoryPoint>> fetchHistory(
    String deviceId, {
    required DateTime from,
    required DateTime to,
    required int bucketMinutes,
  });

  // Pokoje
  Stream<List<Room>> watchRooms();
  Future<void> saveRoom(Room room);
  Future<void> deleteRoom(String roomId);

  // Sceny
  Stream<List<Scene>> watchScenes();
  Future<void> saveScene(Scene scene);
  Future<void> deleteScene(String sceneId);
  Future<SceneRunResult> runScene(Scene scene);

  // Asystent AI (przez Hub)
  Future<AssistantReply> askAssistant({
    required String homeId,
    required String locale,
    required List<({bool fromUser, String text})> messages,
  });

  // Integracje
  Stream<List<IntegrationInfo>> watchIntegrations();
  Future<int> connectSuplaToken(String homeId, String token);
  Future<int> connectDemo(String homeId);
  Future<Uri?> oauthUrl(IntegrationProvider provider,
      {required String homeId, required String redirect});
  Future<void> disconnect(String homeId, IntegrationProvider provider);

  void dispose() {}
}

final homeRepositoryProvider = Provider<HomeRepository>((ref) {
  final auth = ref.watch(authRepositoryProvider);
  final repo = auth.isDemo
      ? DemoHomeRepository()
      : SupabaseHomeRepository(sb.Supabase.instance.client);
  ref.onDispose(repo.dispose);
  return repo;
});

/// Produkcja: dane z Supabase (na żywo przez Realtime), polecenia przez Hub.
class SupabaseHomeRepository extends HomeRepository {
  SupabaseHomeRepository(this._db)
      : _hub = HubClient(
          baseUrl: AppConfig.hubUrl,
          accessToken: () => _db.auth.currentSession?.accessToken,
        );

  final sb.SupabaseClient _db;
  final HubClient _hub;

  String? get _uid => _db.auth.currentUser?.id;

  // ───────── Domy ─────────

  @override
  Stream<List<Home>> watchHomes() {
    // Rola pochodzi z home_members, nazwa z homes – łączymy oba strumienie.
    final members = _db
        .from('home_members')
        .stream(primaryKey: ['home_id', 'user_id'])
        .eq('user_id', _uid ?? '');
    return members.asyncMap((rows) async {
      if (rows.isEmpty) return <Home>[];
      final ids = [for (final r in rows) r['home_id'] as String];
      final homes = await _db.from('homes').select('id, name, created_at').inFilter('id', ids).order('created_at');
      final roles = {for (final r in rows) r['home_id'] as String: HomeRole.fromDb(r['role'] as String?)};
      return [
        for (final h in homes)
          Home(id: h['id'] as String, name: h['name'] as String, role: roles[h['id']] ?? HomeRole.guest),
      ];
    });
  }

  @override
  Stream<List<Member>> watchMembers(String homeId) => _db
          .from('home_members')
          .stream(primaryKey: ['home_id', 'user_id'])
          .eq('home_id', homeId)
          .asyncMap((rows) async {
        final ids = [for (final r in rows) r['user_id'] as String];
        final profiles = ids.isEmpty
            ? const <Map<String, dynamic>>[]
            : await _db.from('profiles').select('id, email, display_name').inFilter('id', ids);
        final byId = {for (final p in profiles) p['id'] as String: p};
        final list = [
          for (final r in rows)
            Member(
              userId: r['user_id'] as String,
              role: HomeRole.fromDb(r['role'] as String?),
              email: byId[r['user_id']]?['email'] as String?,
              displayName: byId[r['user_id']]?['display_name'] as String?,
            ),
        ]..sort((a, b) => a.role.index.compareTo(b.role.index));
        return list;
      });

  @override
  Future<void> renameHome(String homeId, String name) =>
      _db.from('homes').update({'name': name}).eq('id', homeId);

  @override
  Future<String> createInvite(String homeId, HomeRole role) async {
    final row = await _db
        .from('home_invites')
        .insert({'home_id': homeId, 'role': role.name})
        .select('code')
        .single();
    return row['code'] as String;
  }

  @override
  Future<String> acceptInvite(String code) async {
    try {
      final res = await _db.rpc('accept_invite', params: {'p_code': code.trim()});
      return res as String;
    } on sb.PostgrestException {
      throw const InviteException();
    }
  }

  @override
  Future<void> setMemberRole(String homeId, String userId, HomeRole role) => _db
      .from('home_members')
      .update({'role': role.name})
      .eq('home_id', homeId)
      .eq('user_id', userId);

  @override
  Future<void> removeMember(String homeId, String userId) =>
      _db.from('home_members').delete().eq('home_id', homeId).eq('user_id', userId);

  // ───────── Urządzenia ─────────

  @override
  Stream<List<Device>> watchDevices() => _db
      .from('devices')
      .stream(primaryKey: ['id'])
      .order('name', ascending: true)
      .map((rows) => rows.map(Device.fromJson).toList());

  @override
  Future<void> send(Device device, DeviceCommand command) =>
      _hub.post('/v1/devices/${device.id}/command', command.toJson());

  @override
  Future<void> updateDevice(Device d) => _db.from('devices').update({
        'name': d.name,
        'room_id': d.roomId,
        'is_favorite': d.isFavorite,
      }).eq('id', d.id);

  @override
  Future<List<HistoryPoint>> fetchHistory(
    String deviceId, {
    required DateTime from,
    required DateTime to,
    required int bucketMinutes,
  }) async {
    final rows = await _db.rpc('device_history', params: {
      'p_device': deviceId,
      'p_from': from.toUtc().toIso8601String(),
      'p_to': to.toUtc().toIso8601String(),
      'p_bucket_minutes': bucketMinutes,
    }) as List;
    return [
      for (final r in rows.cast<Map>())
        HistoryPoint(
          time: DateTime.parse(r['bucket'] as String).toLocal(),
          key: r['key'] as String,
          avg: (r['avg'] as num).toDouble(),
          min: (r['min'] as num).toDouble(),
          max: (r['max'] as num).toDouble(),
          last: (r['last'] as num).toDouble(),
        ),
    ];
  }

  // ───────── Pokoje ─────────

  @override
  Stream<List<Room>> watchRooms() => _db
      .from('rooms')
      .stream(primaryKey: ['id'])
      .order('sort_order')
      .map((rows) => rows.map(Room.fromJson).toList());

  @override
  Future<void> saveRoom(Room room) async {
    final data = {'home_id': room.homeId, 'name': room.name, 'icon': room.icon.name};
    if (room.id.isEmpty) {
      await _db.from('rooms').insert(data);
    } else {
      await _db.from('rooms').update(data).eq('id', room.id);
    }
  }

  @override
  Future<void> deleteRoom(String roomId) => _db.from('rooms').delete().eq('id', roomId);

  // ───────── Sceny ─────────

  @override
  Stream<List<Scene>> watchScenes() => _db
      .from('scenes')
      .stream(primaryKey: ['id'])
      .order('sort_order')
      .map((rows) => rows.map(Scene.fromJson).toList());

  @override
  Future<void> saveScene(Scene scene) async {
    final data = {
      'home_id': scene.homeId,
      'name': scene.name,
      'icon': scene.icon.name,
      'actions': [for (final a in scene.actions) a.toJson()],
    };
    if (scene.isNew) {
      await _db.from('scenes').insert(data);
    } else {
      await _db.from('scenes').update(data).eq('id', scene.id);
    }
  }

  @override
  Future<void> deleteScene(String sceneId) => _db.from('scenes').delete().eq('id', sceneId);

  @override
  Future<SceneRunResult> runScene(Scene scene) async {
    final res = await _hub.post('/v1/scenes/${scene.id}/run', const {});
    return SceneRunResult(
      total: (res['total'] as num?)?.toInt() ?? 0,
      failed: (res['failed'] as num?)?.toInt() ?? 0,
    );
  }

  // ───────── Asystent ─────────

  @override
  Future<AssistantReply> askAssistant({
    required String homeId,
    required String locale,
    required List<({bool fromUser, String text})> messages,
  }) async {
    final res = await _hub.post('/v1/assistant', {
      'homeId': homeId,
      'locale': locale,
      'messages': [
        for (final m in messages) {'role': m.fromUser ? 'user' : 'assistant', 'content': m.text},
      ],
    });
    return AssistantReply(
      reply: res['reply'] as String? ?? '',
      actions: [
        for (final a in (res['clientActions'] as List? ?? const []))
          ?AssistantClientAction.fromJson(Map<String, dynamic>.from(a as Map)),
      ],
      done: [
        for (final d in (res['done'] as List? ?? const []))
          if (d is Map)
            AssistantDone(
              name: d['name'] as String? ?? '',
              command: d['kind'] == 'device' && d['command'] is Map
                  ? DeviceCommand.fromJson(Map<String, dynamic>.from(d['command'] as Map))
                  : null,
            ),
      ],
      executed: (res['executed'] as num?)?.toInt() ?? 0,
      failed: (res['failed'] as num?)?.toInt() ?? 0,
      denied: (res['denied'] as num?)?.toInt() ?? 0,
    );
  }

  // ───────── Integracje ─────────

  @override
  Stream<List<IntegrationInfo>> watchIntegrations() => _db
      .from('integrations')
      .stream(primaryKey: ['id'])
      .map((rows) => rows.map(IntegrationInfo.fromJson).toList());

  @override
  Future<int> connectSuplaToken(String homeId, String token) async {
    final res = await _hub.post('/v1/integrations/supla/token', {'token': token.trim(), 'homeId': homeId});
    return (res['devices'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<int> connectDemo(String homeId) async {
    final res = await _hub.post('/v1/integrations/demo/connect', {'homeId': homeId});
    return (res['devices'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<Uri?> oauthUrl(IntegrationProvider provider,
      {required String homeId, required String redirect}) async {
    try {
      final res = await _hub.get(
        '/v1/integrations/${provider.name}/authorize',
        {'redirect': redirect, 'homeId': homeId},
      );
      return Uri.parse(res['url'] as String);
    } on HubException catch (e) {
      if (e.code == 'provider_not_configured') return null;
      rethrow;
    }
  }

  @override
  Future<void> disconnect(String homeId, IntegrationProvider provider) =>
      _hub.delete('/v1/integrations/${provider.name}?homeId=$homeId');
}
