import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show immutable;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../core/auth/auth_repository.dart';
import '../core/config.dart';
import '../domain/activity.dart';
import '../domain/automation.dart';
import '../domain/charts.dart';
import '../domain/device.dart';
import '../domain/home.dart';
import '../domain/integration.dart';
import 'demo_home_repository.dart';
import 'hub_client.dart';

class InviteException implements Exception {
  const InviteException();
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
  /// [meta]: dodatki dla innych otwartych aplikacji (okno nadawcy i pokazany
  /// ruch bramy) — Hub zapisuje je we wpisie historii.
  Future<void> send(Device device, DeviceCommand command, {Map<String, Object?> meta = const {}});
  Future<void> updateDevice(Device device);

  /// Wszystkie dane do wykresów urządzenia (serwis analityki przez Hub).
  /// [range]: '24h', '7d' albo '30d'.
  /// [end]: koniec zakresu (wyszukiwanie po dacie); brak = do teraz.
  Future<ChartsData> fetchCharts(String deviceId, String range, {DateTime? end});

  /// Historia domu z ostatnich [days] dni, najnowsze wpisy pierwsze, na żywo.
  Stream<List<ActivityEvent>> watchActivity(String homeId, {int days = 7});

  // Pokoje
  Stream<List<Room>> watchRooms();
  Future<void> saveRoom(Room room);
  Future<void> deleteRoom(String roomId);

  // Sceny
  Stream<List<Scene>> watchScenes();
  Future<void> saveScene(Scene scene);
  Future<void> deleteScene(String sceneId);
  Future<SceneRunResult> runScene(Scene scene, {String? client});

  // Automatyzacje (wykonuje je Hub)
  Stream<List<Automation>> watchAutomations();
  Future<void> saveAutomation(Automation automation);
  Future<void> deleteAutomation(String automationId);
  Future<void> setAutomationEnabled(String automationId, bool enabled);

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

  // Kamery (model instalatora)
  /// Czy zalogowany użytkownik jest administratorem platformy (instalatorem).
  Future<bool> isPlatformAdmin();

  /// Kamery Imou na koncie instalatora (tylko administrator platformy).
  Future<List<InstallerCamera>> imouCameras();

  /// Przypisuje kamery Imou do domu (pusta lista = odpięcie).
  Future<int> assignImouCameras(String homeId, List<InstallerCamera> cameras);

  /// Aktualne zdjęcie z kamery (JPEG) — przez Hub.
  Future<Uint8List> cameraSnapshot(String cameraDeviceId);

  /// Adresy strumienia na żywo (HLS) z kamery — przez Hub; pierwszy
  /// preferowany, kolejne zapasowe.
  Future<List<String>> cameraLive(String cameraDeviceId, {bool hd = false});

  /// Dokończenie logowania kontem Imou (kod z powrotu); zwraca wynik testu.
  Future<Map<String, dynamic>> completeImouOAuth(String homeId, String code);

  /// Kamera podglądu dla urządzenia (null = bez kamery).
  Future<void> setDeviceCamera(String deviceId, String? cameraId);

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
    // Rola pochodzi z home_members, nazwa z homes — oba strumienie na żywo,
    // więc zmiana nazwy domu od razu pojawia się na każdym urządzeniu.
    final uid = _uid ?? '';
    List<Map<String, dynamic>>? memberRows;
    final homesById = <String, Map<String, dynamic>>{};
    var homesLoaded = false;
    StreamSubscription<List<Map<String, dynamic>>>? subMembers;
    StreamSubscription<List<Map<String, dynamic>>>? subHomes;
    late final StreamController<List<Home>> out;

    void emit() {
      final rows = memberRows;
      if (rows == null || !homesLoaded || out.isClosed) return;
      final roles = {for (final r in rows) r['home_id'] as String: HomeRole.fromDb(r['role'] as String?)};
      final list = [
        for (final id in roles.keys)
          if (homesById[id] != null)
            (homesById[id]!, Home(id: id, name: homesById[id]!['name'] as String, role: roles[id]!)),
      ]..sort((a, b) => (a.$1['created_at'] as String? ?? '').compareTo(b.$1['created_at'] as String? ?? ''));
      out.add([for (final h in list) h.$2]);
    }

    Future<void> onMembers(List<Map<String, dynamic>> rows) async {
      memberRows = rows;
      // Nowo dołączony dom: jego wiersz nie zmienił się, więc strumień domów
      // go nie przyśle — dociągamy brakujące jednym zapytaniem.
      final missing = [
        for (final r in rows)
          if (!homesById.containsKey(r['home_id'])) r['home_id'] as String,
      ];
      if (missing.isNotEmpty) {
        try {
          final fetched = await _db.from('homes').select('id, name, created_at').inFilter('id', missing);
          for (final h in fetched) {
            homesById[h['id'] as String] = h;
          }
        } catch (_) {}
      }
      emit();
    }

    out = StreamController<List<Home>>(
      onListen: () {
        subMembers = _db
            .from('home_members')
            .stream(primaryKey: ['home_id', 'user_id'])
            .eq('user_id', uid)
            .listen((rows) => onMembers(rows), onError: out.addError);
        subHomes = _db.from('homes').stream(primaryKey: ['id']).listen((rows) {
          for (final h in rows) {
            homesById[h['id'] as String] = h;
          }
          homesLoaded = true;
          emit();
        }, onError: (Object e) {
          // Bez Realtime na tabeli domów lista nadal działa (bez nazw na żywo).
          homesLoaded = true;
          emit();
        });
      },
      onCancel: () async {
        await subMembers?.cancel();
        await subHomes?.cancel();
      },
    );
    return out.stream;
  }

  @override
  Stream<List<Member>> watchMembers(String homeId) {
    // Skład domu i role z home_members, nicki i zdjęcia z profiles — oba
    // strumienie na żywo: zmiana nicku albo zdjęcia u domownika od razu
    // pojawia się u wszystkich (lista domowników, historia, powiadomienia).
    List<Map<String, dynamic>>? memberRows;
    final profiles = <String, Map<String, dynamic>>{};
    var profilesLoaded = false;
    StreamSubscription<List<Map<String, dynamic>>>? subMembers;
    StreamSubscription<List<Map<String, dynamic>>>? subProfiles;
    late final StreamController<List<Member>> out;

    void emit() {
      final rows = memberRows;
      if (rows == null || !profilesLoaded || out.isClosed) return;
      out.add([
        for (final r in rows)
          Member(
            userId: r['user_id'] as String,
            role: HomeRole.fromDb(r['role'] as String?),
            email: profiles[r['user_id']]?['email'] as String?,
            displayName: profiles[r['user_id']]?['display_name'] as String?,
            avatarUrl: profiles[r['user_id']]?['avatar_url'] as String?,
          ),
      ]..sort((a, b) => a.role.index.compareTo(b.role.index)));
    }

    Future<void> onMembers(List<Map<String, dynamic>> rows) async {
      memberRows = rows;
      // Nowy domownik: jego profil nie zmienił się, więc strumień profili
      // go nie przyśle — dociągamy brakujące jednym zapytaniem.
      final missing = [
        for (final r in rows)
          if (!profiles.containsKey(r['user_id'])) r['user_id'] as String,
      ];
      if (missing.isNotEmpty) {
        try {
          final fetched =
              await _db.from('profiles').select('id, email, display_name, avatar_url').inFilter('id', missing);
          for (final p in fetched) {
            profiles[p['id'] as String] = p;
          }
        } catch (_) {}
      }
      emit();
    }

    out = StreamController<List<Member>>(
      onListen: () {
        subMembers = _db
            .from('home_members')
            .stream(primaryKey: ['home_id', 'user_id'])
            .eq('home_id', homeId)
            .listen((rows) => onMembers(rows), onError: out.addError);
        // RLS: widać tylko własny profil i profile osób ze wspólnych domów.
        subProfiles = _db.from('profiles').stream(primaryKey: ['id']).listen((rows) {
          for (final p in rows) {
            profiles[p['id'] as String] = p;
          }
          profilesLoaded = true;
          emit();
        }, onError: (Object e) {
          profilesLoaded = true;
          emit();
        });
      },
      onCancel: () async {
        await subMembers?.cancel();
        await subProfiles?.cancel();
      },
    );
    return out.stream;
  }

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
  Future<void> send(Device device, DeviceCommand command, {Map<String, Object?> meta = const {}}) =>
      _hub.post('/v1/devices/${device.id}/command', {...meta, ...command.toJson()});

  @override
  Stream<List<ActivityEvent>> watchActivity(String homeId, {int days = 7}) => _db
      .from('events')
      .stream(primaryKey: ['id'])
      .eq('home_id', homeId)
      .order('created_at', ascending: false)
      .limit(1500)
      .map((rows) {
        final cutoff = DateTime.now().subtract(Duration(days: days));
        return [
          for (final r in rows)
            if (DateTime.parse(r['created_at'] as String).isAfter(cutoff))
              ActivityEvent.fromJson(r),
        ];
      });

  @override
  Future<void> updateDevice(Device d) => _db.from('devices').update({
        'name': d.name,
        'room_id': d.roomId,
        'is_favorite': d.isFavorite,
      }).eq('id', d.id);

  @override
  Future<ChartsData> fetchCharts(String deviceId, String range, {DateTime? end}) async => ChartsData.fromJson(
        await _hub.get('/v1/devices/$deviceId/charts', {
          'range': range,
          if (end != null) 'end': end.toUtc().toIso8601String(),
        }),
      );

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

  // ───────── Automatyzacje ─────────

  @override
  Stream<List<Automation>> watchAutomations() => _db
      .from('automations')
      .stream(primaryKey: ['id'])
      .order('created_at')
      .map((rows) => [for (final r in rows) ?Automation.fromJson(r)]);

  @override
  Future<void> saveAutomation(Automation a) async {
    final data = {
      'home_id': a.homeId,
      'name': a.name,
      'enabled': a.enabled,
      'trigger': a.trigger.toJson(),
      'conditions': a.conditions,
      'actions': [for (final x in a.actions) x.toJson()],
    };
    if (a.isNew) {
      await _db.from('automations').insert({...data, 'created_by': _uid});
    } else {
      await _db.from('automations').update(data).eq('id', a.id);
    }
  }

  @override
  Future<void> deleteAutomation(String automationId) => _db.from('automations').delete().eq('id', automationId);

  @override
  Future<void> setAutomationEnabled(String automationId, bool enabled) =>
      _db.from('automations').update({'enabled': enabled}).eq('id', automationId);

  @override
  Future<SceneRunResult> runScene(Scene scene, {String? client}) async {
    final res = await _hub.post('/v1/scenes/${scene.id}/run', {'client': ?client});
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

  // ───────── Kamery ─────────

  bool? _platformAdmin;

  @override
  Future<bool> isPlatformAdmin() async {
    if (_platformAdmin != null) return _platformAdmin!;
    try {
      final me = await _hub.get('/v1/me');
      return _platformAdmin = me['platformAdmin'] == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<InstallerCamera>> imouCameras() async {
    final res = await _hub.get('/v1/admin/imou/cameras');
    return [
      for (final c in (res['cameras'] as List? ?? const []))
        InstallerCamera.fromJson(Map<String, dynamic>.from(c as Map)),
    ];
  }

  @override
  Future<int> assignImouCameras(String homeId, List<InstallerCamera> cameras) async {
    final res = await _hub.post('/v1/integrations/imou/cameras', {
      'homeId': homeId,
      'cameras': [for (final c in cameras) {'deviceId': c.deviceId, 'channelId': c.channelId}],
    });
    return (res['cameras'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<Uint8List> cameraSnapshot(String cameraDeviceId) => _hub.getBytes('/v1/devices/$cameraDeviceId/snapshot');

  @override
  Future<List<String>> cameraLive(String cameraDeviceId, {bool hd = false}) async {
    final res = await _hub.get('/v1/devices/$cameraDeviceId/live', {'quality': hd ? 'hd' : 'sd'});
    final hls = res['hls'];
    if (hls is! String || hls.isEmpty) throw HubException(502, 'live_failed');
    final alts = (res['alts'] as List?)?.whereType<String>() ?? const <String>[];
    return [hls, ...alts];
  }

  @override
  Future<Map<String, dynamic>> completeImouOAuth(String homeId, String code) =>
      _hub.post('/v1/integrations/imou/oauth', {'homeId': homeId, 'code': code});

  @override
  Future<void> setDeviceCamera(String deviceId, String? cameraId) =>
      _db.from('devices').update({'camera_id': cameraId}).eq('id', deviceId);
}

/// Kamera na koncie instalatora (do przypisania domowi).
@immutable
class InstallerCamera {
  const InstallerCamera({required this.deviceId, required this.channelId, required this.name, this.model, this.online = true});
  final String deviceId;
  final String channelId;
  final String name;
  final String? model;
  final bool online;

  /// Tak samo jak `external_id` urządzenia w bazie.
  String get externalId => '$deviceId:$channelId';

  factory InstallerCamera.fromJson(Map<String, dynamic> j) => InstallerCamera(
        deviceId: j['deviceId'] as String,
        channelId: '${j['channelId'] ?? '0'}',
        name: j['name'] as String? ?? j['deviceId'] as String,
        model: j['model'] as String?,
        online: j['online'] != false,
      );
}
