import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../core/auth/auth_repository.dart';
import '../core/config.dart';
import '../domain/device.dart';
import '../domain/integration.dart';
import 'demo_home_repository.dart';
import 'hub_client.dart';

/// Wszystko, co aplikacja wie o domu: urządzenia, integracje, sterowanie.
abstract class HomeRepository {
  Stream<List<Device>> watchDevices();
  Stream<List<IntegrationInfo>> watchIntegrations();

  Future<void> send(Device device, DeviceCommand command);

  /// Zwraca liczbę znalezionych urządzeń.
  Future<int> connectSuplaToken(String token);

  /// Adres strony zgody OAuth (null = OAuth niedostępny).
  Future<Uri?> oauthUrl(IntegrationProvider provider, {required String redirect});

  Future<void> disconnect(IntegrationProvider provider);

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

/// Urządzenia z nałożonymi „optymistycznymi” zmianami, które czekają
/// na potwierdzenie z Huba.
final devicesProvider = StreamProvider<List<Device>>((ref) {
  // Przeładuj przy zmianie użytkownika.
  ref.watch(authRepositoryProvider.select((a) => a.currentUser?.id));
  return ref.watch(homeRepositoryProvider).watchDevices();
});

final integrationsProvider = StreamProvider<Map<IntegrationProvider, IntegrationInfo>>((ref) {
  ref.watch(authRepositoryProvider.select((a) => a.currentUser?.id));
  return ref.watch(homeRepositoryProvider).watchIntegrations().map(
        (list) => {
          for (final p in IntegrationProvider.values)
            p: list.firstWhere(
              (i) => i.provider == p,
              orElse: () => IntegrationInfo(provider: p),
            ),
        },
      );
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

  @override
  Stream<List<Device>> watchDevices() => _db
      .from('devices')
      .stream(primaryKey: ['id'])
      .order('name', ascending: true)
      .map((rows) => rows.map(Device.fromJson).toList());

  @override
  Stream<List<IntegrationInfo>> watchIntegrations() => _db
      .from('integrations')
      .stream(primaryKey: ['id'])
      .map((rows) => rows.map(IntegrationInfo.fromJson).toList());

  @override
  Future<void> send(Device device, DeviceCommand command) =>
      _hub.post('/v1/devices/${device.id}/command', command.toJson());

  @override
  Future<int> connectSuplaToken(String token) async {
    final res = await _hub.post('/v1/integrations/supla/token', {'token': token.trim()});
    return (res['devices'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<Uri?> oauthUrl(IntegrationProvider provider, {required String redirect}) async {
    try {
      final res = await _hub.get(
        '/v1/integrations/${provider.name}/authorize',
        {'redirect': redirect},
      );
      return Uri.parse(res['url'] as String);
    } on HubException catch (e) {
      if (e.code == 'provider_not_configured') return null;
      rethrow;
    }
  }

  @override
  Future<void> disconnect(IntegrationProvider provider) =>
      _hub.delete('/v1/integrations/${provider.name}');
}
