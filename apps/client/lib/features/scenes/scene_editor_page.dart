import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/home_context.dart';
import '../../data/home_repository.dart';
import '../../domain/device.dart';
import '../../domain/home.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shared/labels.dart';
import '../shell/page_scaffold.dart';
import '../../core/router.dart';

/// Polecenia, które można zaplanować w scenie dla danego typu urządzenia.
List<DeviceCommand> sceneOptionsFor(Device d) => switch (d.type) {
      DeviceType.light ||
      DeviceType.socket ||
      DeviceType.switchRelay ||
      DeviceType.rgbLight ||
      DeviceType.thermostat =>
        const [
          DeviceCommand.turnOn(),
          DeviceCommand.turnOff(),
        ],
      DeviceType.dimmer => const [
          DeviceCommand.turnOff(),
          DeviceCommand.setBrightness(30),
          DeviceCommand.setBrightness(60),
          DeviceCommand.setBrightness(100),
        ],
      DeviceType.rollerShutter => const [
          DeviceCommand.setPosition(100),
          DeviceCommand.setPosition(50),
          DeviceCommand.setPosition(0),
        ],
      // Brama/garaż z czujnikiem: „Otwórz/Zamknij” są bezpieczne (Supla
      // sprawdza czujnik). Bez czujnika zostaje tylko impuls „Krok”.
      DeviceType.gate || DeviceType.garageDoor => d.hasSensor
          ? const [DeviceCommand.close(), DeviceCommand.open(), DeviceCommand.openClose()]
          : const [DeviceCommand.openClose()],
      DeviceType.lock => const [DeviceCommand.open()],
      DeviceType.valve => d.kind == 'percentage' ? const [] : const [DeviceCommand.close(), DeviceCommand.open()],
      _ => const [],
    };

/// Polecenie odtwarzające obecny stan urządzenia (do „Wypełnij obecnym stanem”).
DeviceCommand? commandFromState(Device d) => switch (d.type) {
      DeviceType.light || DeviceType.socket || DeviceType.switchRelay || DeviceType.thermostat =>
        d.isOn ? const DeviceCommand.turnOn() : const DeviceCommand.turnOff(),
      DeviceType.rgbLight => d.isOn && d.color != null
          ? DeviceCommand.setColor(d.color!, d.colorBrightness ?? 100)
          : const DeviceCommand.turnOff(),
      DeviceType.gate || DeviceType.garageDoor when d.hasSensor && d.closed != null =>
        d.closed! ? const DeviceCommand.close() : const DeviceCommand.open(),
      DeviceType.dimmer => d.isOn
          ? DeviceCommand.setBrightness(d.brightness ?? 100)
          : const DeviceCommand.turnOff(),
      DeviceType.rollerShutter =>
        d.position == null ? null : DeviceCommand.setPosition(d.position!),
      _ => null,
    };

class SceneEditorPage extends ConsumerStatefulWidget {
  const SceneEditorPage({super.key, this.sceneId});

  /// null = nowa scena.
  final String? sceneId;

  @override
  ConsumerState<SceneEditorPage> createState() => _SceneEditorPageState();
}

class _SceneEditorPageState extends ConsumerState<SceneEditorPage> {
  final _name = TextEditingController();
  final _form = GlobalKey<FormState>();
  SceneIcon _icon = SceneIcon.night;
  final Map<String, DeviceCommand> _actions = {};
  bool _loaded = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _loadOnce(Scene? existing) {
    if (_loaded) return;
    _loaded = true;
    if (existing != null) {
      _name.text = existing.name;
      _icon = existing.icon;
      for (final a in existing.actions) {
        _actions[a.deviceId] = a.command;
      }
    }
  }

  void _fillFromCurrent(List<Device> devices) {
    setState(() {
      for (final d in devices) {
        final c = commandFromState(d);
        if (c != null) _actions[d.id] = c;
      }
    });
  }

  Future<void> _save(Scene? existing) async {
    final l = AppLocalizations.of(context);
    final home = ref.read(currentHomeProvider);
    if (home == null || !_form.currentState!.validate()) return;
    if (_actions.isEmpty) {
      setState(() => _error = l.sceneNoActions);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final scene = Scene(
      id: existing?.id ?? '',
      homeId: home.id,
      name: _name.text.trim(),
      icon: _icon,
      actions: [
        for (final e in _actions.entries) SceneAction(deviceId: e.key, command: e.value),
      ],
    );
    try {
      await ref.read(homeRepositoryProvider).saveScene(scene);
      if (mounted) context.go(AppDestination.scenes.path);
    } catch (_) {
      if (mounted) setState(() => _error = l.genericError);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final scenes = ref.watch(scenesProvider);
    final existing = widget.sceneId == null
        ? null
        : scenes.where((s) => s.id == widget.sceneId).firstOrNull;
    if (widget.sceneId != null && existing == null) {
      return PageScaffold(
        title: l.editScene,
        children: const [Center(child: CircularProgressIndicator())],
      );
    }
    _loadOnce(existing);

    final devices = (ref.watch(homeDevicesProvider).value ?? const <Device>[])
        .where((d) => sceneOptionsFor(d).isNotEmpty)
        .toList();
    final rooms = {for (final r in ref.watch(roomsProvider)) r.id: r.name};

    return PageScaffold(
      title: existing == null ? l.newScene : l.editScene,
      leading: IconButton(
        tooltip: l.cancel,
        onPressed: () => context.go(AppDestination.scenes.path),
        icon: const Icon(Icons.arrow_back),
      ),
      action: FilledButton.icon(
        onPressed: _saving ? null : () => _save(existing),
        icon: const Icon(Icons.check),
        label: Text(l.save),
      ),
      children: [
        Form(
          key: _form,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _name,
                    decoration: InputDecoration(labelText: l.sceneName),
                    validator: (v) => (v?.trim().isEmpty ?? true) ? l.nameRequired : null,
                  ),
                  const SizedBox(height: 16),
                  Text(l.iconLabel, style: text.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final i in SceneIcon.values)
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
        ),
        const SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Text(l.sceneActions, style: text.titleLarge),
            OutlinedButton.icon(
              onPressed: devices.isEmpty ? null : () => _fillFromCurrent(devices),
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(l.sceneFromCurrent),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(l.sceneFromCurrentHint, style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Semantics(liveRegion: true, child: Text(_error!, style: TextStyle(color: scheme.error))),
        ],
        const SizedBox(height: 12),
        if (devices.isEmpty)
          Card(child: Padding(padding: const EdgeInsets.all(24), child: Text(l.devicesEmptyBody)))
        else
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final d in devices) ...[
                  SceneActionRow(
                    device: d,
                    roomName: rooms[d.roomId],
                    value: _actions[d.id],
                    onChanged: (c) => setState(() {
                      if (c == null) {
                        _actions.remove(d.id);
                      } else {
                        _actions[d.id] = c;
                      }
                    }),
                  ),
                  if (d != devices.last) const Divider(height: 1),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Wiersz „urządzenie + polecenie” — wspólny dla scen i automatyzacji.
class SceneActionRow extends StatelessWidget {
  const SceneActionRow({
    super.key,
    required this.device,
    required this.roomName,
    required this.value,
    required this.onChanged,
  });

  final Device device;
  final String? roomName;
  final DeviceCommand? value;
  final ValueChanged<DeviceCommand?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final options = sceneOptionsFor(device);
    // Wartość spoza listy (np. jasność 45% z „obecnego stanu”) też pokazujemy.
    final all = [...options, if (value != null && !options.contains(value)) value!];
    final included = value != null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          SizedBox(
            width: 280,
            child: CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: included,
              onChanged: (v) => onChanged(v == true ? options.first : null),
              title: Text(device.name),
              subtitle: roomName == null ? null : Text(roomName!),
              secondary: Icon(device.type.icon),
            ),
          ),
          if (included)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final c in all)
                  ChoiceChip(
                    label: Text(commandLabel(l, c)),
                    selected: value == c,
                    onSelected: (_) => onChanged(c),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
