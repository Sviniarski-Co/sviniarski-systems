import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/home_context.dart';
import '../../data/home_repository.dart';
import '../../domain/activity.dart';
import '../../domain/device.dart';
import '../../domain/home.dart';
import '../../domain/integration.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shared/labels.dart';

/// Historia bieżącego domu (ostatnie 7 dni), na żywo.
final activityProvider = StreamProvider<HomeActivity>((ref) {
  final homeId = ref.watch(currentHomeProvider.select((h) => h?.id));
  if (homeId == null) return Stream.value(const HomeActivity(null, []));
  return ref
      .watch(homeRepositoryProvider)
      .watchActivity(homeId)
      .map((events) => HomeActivity(homeId, events));
});

/// Nazwa urządzenia: zapamiętana we wpisie (stan z chwili zdarzenia),
/// a gdy jej brak — aktualna z listy urządzeń.
String activityDevice(AppLocalizations l, ActivityEvent e, Map<String, Device> devices) =>
    e.str('device') ?? devices[e.deviceId]?.name ?? '—';

HomeRole? _role(String? v) =>
    HomeRole.values.where((r) => r.name == v).firstOrNull;

String _provider(String? v) =>
    IntegrationProvider.values.where((p) => p.name == v).firstOrNull?.displayName ?? (v ?? '');

String _stateLabel(AppLocalizations l, String key, bool value) => switch (key) {
      'on' => value ? l.deviceOn : l.deviceOff,
      'closed' => value ? l.stateClosed : l.stateOpen,
      'detected' => value ? l.detectedYes : l.detectedNo,
      _ => '$key: $value',
    };

/// Opis wpisu jednym zdaniem, np. „Brama wjazdowa: Otwórz”.
String describeActivity(AppLocalizations l, ActivityEvent e, Map<String, Device> devices) {
  final device = activityDevice(l, e, devices);
  final name = e.str('name') ?? '';
  final from = e.str('from') ?? '';
  final to = e.str('to') ?? '';
  switch (e.kind) {
    case 'command':
      final cmd = commandLabel(l, DeviceCommand.fromJson(Map<String, dynamic>.from(e.payload)));
      final via = e.str('via') == 'assistant' ? ' (${l.historyAssistant})' : '';
      return '$device: $cmd$via';
    case 'scene_run':
      final via = e.str('via') == 'assistant' ? ' (${l.historyAssistant})' : '';
      return '${l.historySceneRun(name)}$via';
    case 'automation_run':
      final failed = (e.payload['failed'] as num?)?.toInt() ?? 0;
      return failed == 0 ? l.historyAutomationRun(name) : l.historyAutomationPartial(name, failed);
    case 'automation_created':
      return l.historyAutomationCreated(name);
    case 'automation_updated':
      return l.historyAutomationUpdated(name);
    case 'automation_deleted':
      return l.historyAutomationDeleted(name);
    case 'automation_enabled':
      return l.historyAutomationEnabled(name);
    case 'automation_disabled':
      return l.historyAutomationDisabled(name);
    case 'state_changed':
      return '$device: ${_stateLabel(l, e.str('key') ?? '', e.payload['value'] == true)}';
    case 'online_changed':
      return '$device: ${e.payload['value'] == true ? l.historyOnline : l.historyOffline}';
    case 'device_renamed':
      return l.historyDeviceRenamed(from, to);
    case 'device_moved':
      return l.historyDeviceMoved(device, e.str('to') ?? l.historyNoRoom);
    case 'room_created':
      return l.historyRoomCreated(name);
    case 'room_renamed':
      return l.historyRoomRenamed(from, to);
    case 'room_deleted':
      return l.historyRoomDeleted(name);
    case 'scene_created':
      return l.historySceneCreated(name);
    case 'scene_updated':
      return l.historySceneUpdated(name);
    case 'scene_deleted':
      return l.historySceneDeleted(name);
    case 'member_joined':
      return l.historyMemberJoined(name);
    case 'member_removed':
      return e.isSelfLeave ? l.historyMemberLeft(name) : l.historyMemberRemoved(name);
    case 'member_role_changed':
      final r = _role(to);
      return l.historyMemberRole(name, r == null ? to : roleLabel(l, r));
    case 'invite_created':
      final r = _role(e.str('role'));
      return l.historyInviteCreated(r == null ? '' : roleLabel(l, r));
    case 'home_renamed':
      return l.historyHomeRenamed(to);
    case 'integration_connected':
      return l.historyIntegrationConnected(_provider(e.str('provider')));
    case 'integration_disconnected':
      return l.historyIntegrationDisconnected(_provider(e.str('provider')));
    default:
      return e.kind;
  }
}

/// Ikona wpisu: dla stanów i akcji — ikona urządzenia w odpowiednim stanie.
IconData activityIcon(ActivityEvent e, Map<String, Device> devices) {
  final type = DeviceType.fromDb(e.str('type') ?? devices[e.deviceId]?.type.dbName);
  switch (e.kind) {
    case 'command':
      return type.icon;
    case 'state_changed':
      final v = e.payload['value'] == true;
      // „closed = false” to stan aktywny (otwarte), „on = true” też.
      final active = e.str('key') == 'closed' ? !v : v;
      return active ? type.activeIcon : type.icon;
    case 'online_changed':
      return e.payload['value'] == true ? Icons.wifi : Icons.wifi_off;
    case 'scene_run' || 'scene_created' || 'scene_updated' || 'scene_deleted':
      return Icons.auto_awesome_outlined;
    case 'automation_run' || 'automation_created' || 'automation_updated' || 'automation_deleted':
      return Icons.bolt_outlined;
    case 'automation_enabled':
      return Icons.toggle_on_outlined;
    case 'automation_disabled':
      return Icons.toggle_off_outlined;
    case 'room_created' || 'room_renamed' || 'room_deleted':
      return Icons.meeting_room_outlined;
    case 'device_renamed' || 'device_moved':
      return Icons.edit_outlined;
    case 'member_joined':
      return Icons.group_add_outlined;
    case 'member_removed':
      return e.isSelfLeave ? Icons.logout : Icons.person_remove_outlined;
    case 'member_role_changed':
      return Icons.admin_panel_settings_outlined;
    case 'invite_created':
      return Icons.vpn_key_outlined;
    case 'integration_connected' || 'integration_disconnected':
      return Icons.hub_outlined;
    default:
      return Icons.history;
  }
}
