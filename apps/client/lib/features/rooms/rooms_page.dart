import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../data/home_context.dart';
import '../../data/home_repository.dart';
import '../../domain/device.dart';
import '../../domain/home.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shared/labels.dart';
import '../shell/page_scaffold.dart';
import '../shell/section_tabs.dart';

class RoomsPage extends ConsumerWidget {
  const RoomsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final rooms = ref.watch(roomsProvider);
    final devices = ref.watch(homeDevicesProvider).value ?? const <Device>[];
    final canManage = ref.watch(currentRoleProvider)?.canManage ?? false;
    final unassigned = devices.where((d) => d.roomId == null || !rooms.any((r) => r.id == d.roomId)).length;

    return PageScaffold(
      tabs: const SectionTabs.devices(),
      title: l.navRooms,
      action: canManage
          ? FilledButton.icon(
              onPressed: () => showRoomDialog(context, ref),
              icon: const Icon(Icons.add),
              label: Text(l.addRoom),
            )
          : null,
      children: [
        if (rooms.isEmpty)
          _EmptyRooms(canManage: canManage)
        else
          RoomGrid(rooms: rooms, devices: devices),
        if (rooms.isNotEmpty && unassigned > 0) ...[
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.help_outline),
              title: Text(l.noRoom),
              subtitle: Text(l.devicesCount(unassigned)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/rooms/none'),
            ),
          ),
        ],
      ],
    );
  }
}

class _EmptyRooms extends ConsumerWidget {
  const _EmptyRooms({required this.canManage});
  final bool canManage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: Column(
          children: [
            Icon(Icons.meeting_room_outlined, size: 48, color: scheme.primary),
            const SizedBox(height: 16),
            Text(l.roomsEmptyTitle, style: text.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(l.roomsEmptyBody,
                style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
                textAlign: TextAlign.center),
            if (canManage) ...[
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => showRoomDialog(context, ref),
                icon: const Icon(Icons.add),
                label: Text(l.addRoom),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Siatka kart pokoi – używana też na pulpicie.
class RoomGrid extends StatelessWidget {
  const RoomGrid({super.key, required this.rooms, required this.devices});
  final List<Room> rooms;
  final List<Device> devices;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      const gap = 14.0;
      final columns = (c.maxWidth / 220).floor().clamp(2, 5);
      final w = (c.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final r in rooms)
            SizedBox(
              width: w,
              child: RoomCard(room: r, devices: devices.where((d) => d.roomId == r.id).toList()),
            ),
        ],
      );
    });
  }
}

class RoomCard extends StatelessWidget {
  const RoomCard({super.key, required this.room, required this.devices});
  final Room room;
  final List<Device> devices;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final hc = Theme.of(context).extension<BrandTokens>()!.isHighContrast;
    final active = devices.where((d) => d.type.isSwitchable && d.isOn).length;
    final temp = devices.map((d) => d.temperature).whereType<double>().firstOrNull;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go('/rooms/${room.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: active > 0 ? scheme.primary : scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(12),
                      border: hc ? Border.all(color: scheme.primary, width: 2) : null,
                    ),
                    child: Icon(room.icon.icon,
                        color: active > 0 ? scheme.onPrimary : scheme.onSurfaceVariant),
                  ),
                  const Spacer(),
                  if (temp != null)
                    Text('${temp.toStringAsFixed(1)}°',
                        style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 14),
              Text(room.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(
                active > 0
                    ? '${l.devicesCount(devices.length)} · ${l.roomActive(active)}'
                    : l.devicesCount(devices.length),
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dodawanie lub edycja pokoju (nazwa + ikona).
Future<void> showRoomDialog(BuildContext context, WidgetRef ref, {Room? room}) async {
  final home = ref.read(currentHomeProvider);
  if (home == null) return;
  final result = await showDialog<Room>(
    context: context,
    builder: (_) => _RoomDialog(
      room: room ?? Room(id: '', homeId: home.id, name: ''),
    ),
  );
  if (result != null && context.mounted) {
    await guarded(context, () => ref.read(homeRepositoryProvider).saveRoom(result));
  }
}

class _RoomDialog extends StatefulWidget {
  const _RoomDialog({required this.room});
  final Room room;

  @override
  State<_RoomDialog> createState() => _RoomDialogState();
}

class _RoomDialogState extends State<_RoomDialog> {
  late final _name = TextEditingController(text: widget.room.name);
  late RoomIcon _icon = widget.room.icon;
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, widget.room.copyWith(name: _name.text.trim(), icon: _icon));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.room.id.isEmpty ? l.addRoom : l.rename),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _name,
                autofocus: true,
                decoration: InputDecoration(labelText: l.roomName),
                validator: (v) => (v?.trim().isEmpty ?? true) ? l.nameRequired : null,
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 16),
              Text(l.iconLabel, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final i in RoomIcon.values)
                    ChoiceChip(
                      label: Icon(i.icon, size: 22),
                      selected: _icon == i,
                      onSelected: (_) => setState(() => _icon = i),
                      tooltip: i.name,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(onPressed: _submit, child: Text(l.save)),
      ],
    );
  }
}
