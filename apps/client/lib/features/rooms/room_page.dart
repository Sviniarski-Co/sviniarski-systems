import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/device_control.dart';
import '../../data/home_context.dart';
import '../../data/home_repository.dart';
import '../../domain/device.dart';
import '../../domain/home.dart';
import '../../l10n/gen/app_localizations.dart';
import '../devices/device_tile.dart';
import '../shared/labels.dart';
import '../shell/page_scaffold.dart';
import 'rooms_page.dart';

/// Szczegóły pokoju. `roomId == 'none'` pokazuje urządzenia bez pokoju.
class RoomPage extends ConsumerWidget {
  const RoomPage({super.key, required this.roomId});
  final String roomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final rooms = ref.watch(roomsProvider);
    final devices = ref.watch(homeDevicesProvider).value ?? const <Device>[];
    final canManage = ref.watch(currentRoleProvider)?.canManage ?? false;
    final scheme = Theme.of(context).colorScheme;

    final unassignedView = roomId == 'none';
    final room = rooms.where((r) => r.id == roomId).firstOrNull;
    if (!unassignedView && room == null) {
      return PageScaffold(title: l.navRooms, children: [Text(l.roomNotFound)]);
    }
    final inRoom = unassignedView
        ? devices.where((d) => d.roomId == null || !rooms.any((r) => r.id == d.roomId)).toList()
        : devices.where((d) => d.roomId == roomId).toList();

    return PageScaffold(
      title: unassignedView ? l.noRoom : room!.name,
      leading: IconButton(
        tooltip: l.navRooms,
        onPressed: () => context.go('/rooms'),
        icon: const Icon(Icons.arrow_back),
      ),
      action: canManage && !unassignedView
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _assign(context, ref, room!, devices),
                  icon: const Icon(Icons.playlist_add_check),
                  label: Text(l.assignDevices),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'edit') await showRoomDialog(context, ref, room: room);
                    if (v == 'delete' && context.mounted) {
                      if (await confirmDialog(context, l.deleteRoomConfirm(room!.name)) && context.mounted) {
                        await guarded(context, () => ref.read(homeRepositoryProvider).deleteRoom(room.id));
                        if (context.mounted) context.go('/rooms');
                      }
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'edit', child: Text(l.rename)),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(l.delete, style: TextStyle(color: scheme.error)),
                    ),
                  ],
                ),
              ],
            )
          : null,
      children: [
        if (inRoom.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(l.roomEmpty,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.onSurfaceVariant)),
            ),
          )
        else
          DeviceGrid(devices: inRoom),
      ],
    );
  }

  Future<void> _assign(BuildContext context, WidgetRef ref, Room room, List<Device> devices) async {
    final selected = await showDialog<Set<String>>(
      context: context,
      builder: (_) => _AssignDialog(room: room, devices: devices),
    );
    if (selected == null || !context.mounted) return;
    final control = ref.read(deviceControlProvider);
    await guarded(context, () async {
      for (final d in devices) {
        final shouldBeHere = selected.contains(d.id);
        final isHere = d.roomId == room.id;
        if (shouldBeHere && !isHere) await control.moveToRoom(d, room.id);
        if (!shouldBeHere && isHere) await control.moveToRoom(d, null);
      }
    });
  }
}

class _AssignDialog extends StatefulWidget {
  const _AssignDialog({required this.room, required this.devices});
  final Room room;
  final List<Device> devices;

  @override
  State<_AssignDialog> createState() => _AssignDialogState();
}

class _AssignDialogState extends State<_AssignDialog> {
  late final Set<String> _selected = {
    for (final d in widget.devices)
      if (d.roomId == widget.room.id) d.id,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text('${l.assignDevices}: ${widget.room.name}'),
      content: SizedBox(
        width: 420,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final d in widget.devices)
              CheckboxListTile(
                value: _selected.contains(d.id),
                secondary: Icon(d.type.icon),
                title: Text(d.name),
                onChanged: (v) => setState(() => v == true ? _selected.add(d.id) : _selected.remove(d.id)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(onPressed: () => Navigator.pop(context, _selected), child: Text(l.save)),
      ],
    );
  }
}
