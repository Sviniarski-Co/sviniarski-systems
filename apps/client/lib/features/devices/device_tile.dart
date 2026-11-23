import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/device_control.dart';
import '../../data/home_context.dart';
import '../../domain/device.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shared/labels.dart';

/// Kafelek urządzenia. Kontrolki zależą od typu, nie od marki –
/// przekaźnik Supli i Sonoff wyglądają i działają tak samo.
class DeviceTile extends ConsumerWidget {
  const DeviceTile({super.key, required this.device});
  final Device device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final hc = Theme.of(context).extension<BrandTokens>()!.isHighContrast;
    final d = device;
    final active = _isActive(d);

    Future<void> send(DeviceCommand c) async {
      try {
        await ref.read(deviceControlProvider).send(d, c);
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(l.commandFailed)));
        }
      }
    }

    final role = ref.watch(currentRoleProvider);
    final canControl = role?.canControl ?? true;
    final canManage = role?.canManage ?? false;
    final accent = scheme.primary;
    final tileColor = active && !hc
        ? Color.alphaBlend(accent.withValues(alpha: 0.10), scheme.surfaceContainerLowest)
        : scheme.surfaceContainerLowest;

    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: MediaQuery.of(context).disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 200),
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: active ? accent : scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(12),
            border: hc ? Border.all(color: scheme.primary, width: 2) : null,
          ),
          child: Icon(
            active ? d.type.activeIcon : d.type.icon,
            color: active ? scheme.onPrimary : scheme.onSurfaceVariant,
          ),
        ),
        const Spacer(),
        if (d.isFavorite)
          Padding(
            padding: const EdgeInsets.only(right: 4, top: 2),
            child: Icon(Icons.star_rounded, size: 20, color: scheme.primary,
                semanticLabel: l.favoriteRemove),
          ),
        if (!d.online)
          _Badge(label: l.deviceOffline, color: scheme.error)
        else
          _Badge(label: d.provider.displayName, color: scheme.onSurfaceVariant),
        if (canManage) _DeviceMenu(device: d),
      ],
    );

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header,
        const SizedBox(height: 14),
        Text(d.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        IgnorePointer(
          ignoring: !canControl,
          child: _Controls(device: d, send: send),
        ),
      ],
    );

    final switchable = d.type.isSwitchable && d.online && canControl;

    return Semantics(
      container: true,
      label: d.name,
      child: Card(
        color: tileColor,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: switchable ? () => send(const DeviceCommand.toggle()) : null,
          child: Padding(padding: const EdgeInsets.all(16), child: body),
        ),
      ),
    );
  }

  static bool _isActive(Device d) => switch (d.type) {
        DeviceType.light ||
        DeviceType.socket ||
        DeviceType.switchRelay ||
        DeviceType.dimmer =>
          d.isOn,
        DeviceType.rollerShutter => (d.position ?? 0) > 0,
        DeviceType.gate => d.closed == false,
        _ => d.online,
      };
}

/// Menu kafelka: ulubione, pokój, nazwa (dla administratorów domu).
class _DeviceMenu extends ConsumerWidget {
  const _DeviceMenu({required this.device});
  final Device device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final rooms = ref.watch(roomsProvider);
    final control = ref.read(deviceControlProvider);

    return SizedBox(
      width: 32,
      height: 28,
      child: PopupMenuButton<String>(
        padding: EdgeInsets.zero,
        tooltip: l.deviceOptions,
        icon: const Icon(Icons.more_vert, size: 20),
        onSelected: (v) async {
          switch (v) {
            case 'fav':
              await guarded(context, () => control.setFavorite(device, !device.isFavorite));
            case 'rename':
              final name = await textDialog(context,
                  title: l.renameDevice, label: l.deviceName, initial: device.name);
              if (name != null && context.mounted) {
                await guarded(context, () => control.rename(device, name));
              }
            case 'room:':
              await guarded(context, () => control.moveToRoom(device, null));
            default:
              if (v.startsWith('room:')) {
                await guarded(context, () => control.moveToRoom(device, v.substring(5)));
              }
          }
        },
        itemBuilder: (_) => [
          PopupMenuItem(
            value: 'fav',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(device.isFavorite ? Icons.star_outline : Icons.star),
              title: Text(device.isFavorite ? l.favoriteRemove : l.favoriteAdd),
            ),
          ),
          PopupMenuItem(
            value: 'rename',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.edit_outlined),
              title: Text(l.renameDevice),
            ),
          ),
          if (rooms.isNotEmpty) ...[
            const PopupMenuDivider(),
            PopupMenuItem(enabled: false, child: Text(l.moveToRoom)),
            for (final r in rooms)
              CheckedPopupMenuItem(
                value: 'room:${r.id}',
                checked: device.roomId == r.id,
                child: Text(r.name),
              ),
            CheckedPopupMenuItem(
              value: 'room:',
              checked: device.roomId == null,
              child: Text(l.noRoom),
            ),
          ],
        ],
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.device, required this.send});
  final Device device;
  final Future<void> Function(DeviceCommand) send;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);
    final d = device;
    final enabled = d.online;

    switch (d.type) {
      case DeviceType.light:
      case DeviceType.socket:
      case DeviceType.switchRelay:
        return Row(
          children: [
            Expanded(child: Text(d.isOn ? l.deviceOn : l.deviceOff, style: muted)),
            Switch(
              value: d.isOn,
              onChanged: enabled
                  ? (v) => send(v ? const DeviceCommand.turnOn() : const DeviceCommand.turnOff())
                  : null,
            ),
          ],
        );

      case DeviceType.dimmer:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    d.isOn ? '${l.brightnessLabel} ${d.brightness ?? 100}%' : l.deviceOff,
                    style: muted,
                  ),
                ),
                Switch(
                  value: d.isOn,
                  onChanged: enabled
                      ? (v) => send(v ? const DeviceCommand.turnOn() : const DeviceCommand.turnOff())
                      : null,
                ),
              ],
            ),
            _PercentSlider(
              label: l.brightnessLabel,
              value: d.isOn ? (d.brightness ?? 100) : 0,
              enabled: enabled,
              onCommit: (v) => send(DeviceCommand.setBrightness(v)),
            ),
          ],
        );

      case DeviceType.rollerShutter:
        final pos = d.position ?? 0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.positionOpen(pos), style: muted),
            _PercentSlider(
              label: l.positionOpen(pos),
              value: pos,
              enabled: enabled,
              onCommit: (v) => send(DeviceCommand.setPosition(v)),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton.outlined(
                  tooltip: l.actionClose,
                  onPressed: enabled ? () => send(const DeviceCommand.setPosition(0)) : null,
                  icon: const Icon(Icons.keyboard_arrow_down),
                ),
                IconButton.outlined(
                  tooltip: l.actionStop,
                  onPressed: enabled ? () => send(const DeviceCommand.stop()) : null,
                  icon: const Icon(Icons.stop),
                ),
                IconButton.outlined(
                  tooltip: l.actionOpen,
                  onPressed: enabled ? () => send(const DeviceCommand.setPosition(100)) : null,
                  icon: const Icon(Icons.keyboard_arrow_up),
                ),
              ],
            ),
          ],
        );

      case DeviceType.gate:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              switch (d.closed) {
                true => l.stateClosed,
                false => l.stateOpen,
                null => '—',
              },
              style: muted,
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: enabled ? () => send(const DeviceCommand.openClose()) : null,
              icon: const Icon(Icons.swap_vert),
              label: Text(l.actionOpenClose),
            ),
          ],
        );

      case DeviceType.thermometer:
      case DeviceType.humidity:
        final t = d.temperature;
        final h = d.humidity;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (t != null)
              Text('${t.toStringAsFixed(1)} °C',
                  style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
            if (h != null)
              Text(l.humidityLabel(h.toStringAsFixed(0)),
                  style: t == null
                      ? text.headlineMedium?.copyWith(fontWeight: FontWeight.w700)
                      : muted),
          ],
        );

      case DeviceType.energyMeter:
        final p = d.power;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              p == null
                  ? '—'
                  : p >= 1000
                      ? '${(p / 1000).toStringAsFixed(2)} kW'
                      : '${p.toStringAsFixed(0)} W',
              style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(l.powerLabel, style: muted),
          ],
        );

      case DeviceType.sensor:
        return Text(
          switch (d.closed) {
            true => l.stateClosed,
            false => l.stateOpen,
            null => '—',
          },
          style: muted,
        );

      case DeviceType.other:
        return const SizedBox.shrink();
    }
  }
}

/// Suwak, który wysyła polecenie dopiero po puszczeniu (nie zalewa API).
class _PercentSlider extends StatefulWidget {
  const _PercentSlider({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onCommit,
  });

  final String label;
  final int value;
  final bool enabled;
  final ValueChanged<int> onCommit;

  @override
  State<_PercentSlider> createState() => _PercentSliderState();
}

class _PercentSliderState extends State<_PercentSlider> {
  double? _dragging;

  @override
  Widget build(BuildContext context) {
    final v = (_dragging ?? widget.value.toDouble()).clamp(0, 100).toDouble();
    return Semantics(
      label: widget.label,
      child: Slider(
        value: v,
        max: 100,
        divisions: 20,
        label: '${v.round()}%',
        onChanged: widget.enabled ? (x) => setState(() => _dragging = x) : null,
        onChangeEnd: widget.enabled
            ? (x) {
                setState(() => _dragging = null);
                widget.onCommit(x.round());
              }
            : null,
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(label,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
    );
  }
}

/// Responsywna siatka kafelków.
class DeviceGrid extends StatelessWidget {
  const DeviceGrid({super.key, required this.devices});
  final List<Device> devices;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      const gap = 14.0;
      final columns = (c.maxWidth / 260).floor().clamp(1, 4);
      final w = (c.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final d in devices)
            SizedBox(width: w, child: DeviceTile(key: ValueKey(d.id), device: d)),
        ],
      );
    });
  }
}
