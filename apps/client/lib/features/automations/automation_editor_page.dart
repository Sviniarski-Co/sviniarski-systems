import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../data/home_context.dart';
import '../../data/home_repository.dart';
import '../../domain/automation.dart';
import '../../domain/device.dart';
import '../../l10n/gen/app_localizations.dart';
import '../scenes/scene_editor_page.dart' show SceneActionRow, sceneOptionsFor;
import '../shell/page_scaffold.dart';
import 'automation_labels.dart';

/// Edytor automatyzacji: KIEDY (harmonogram albo zdarzenie urządzenia),
/// WARUNEK (opcjonalnie: tylko w godzinach) i CO ZROBIĆ (sceny, polecenia).
class AutomationEditorPage extends ConsumerStatefulWidget {
  const AutomationEditorPage({super.key, this.automationId});

  /// null = nowa automatyzacja.
  final String? automationId;

  @override
  ConsumerState<AutomationEditorPage> createState() => _AutomationEditorPageState();
}

String _fmt(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
TimeOfDay _parse(String s) => TimeOfDay(hour: int.parse(s.substring(0, 2)), minute: int.parse(s.substring(3, 5)));

class _AutomationEditorPageState extends ConsumerState<AutomationEditorPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _number = TextEditingController();
  bool _loaded = false;
  bool _saving = false;
  String? _error;

  bool _enabled = true;
  TriggerKind _kind = TriggerKind.schedule;
  TimeOfDay _at = const TimeOfDay(hour: 22, minute: 0);
  final Set<int> _days = {};
  String? _deviceId;
  TriggerOption? _option;

  bool _windowOn = false;
  TimeOfDay _from = const TimeOfDay(hour: 18, minute: 0);
  TimeOfDay _to = const TimeOfDay(hour: 23, minute: 0);
  List<Map<String, dynamic>> _otherConditions = const [];

  final Set<String> _scenes = {};
  final Map<String, DeviceCommand> _commands = {};

  @override
  void dispose() {
    _name.dispose();
    _number.dispose();
    super.dispose();
  }

  void _loadOnce(Automation? a, List<Device> devices) {
    if (_loaded) return;
    _loaded = true;
    if (a == null) return;
    _name.text = a.name;
    _enabled = a.enabled;
    _kind = a.trigger.kind;
    if (a.trigger.kind == TriggerKind.schedule) {
      _at = _parse(a.trigger.at);
      _days.addAll(a.trigger.days);
    } else {
      _deviceId = a.trigger.deviceId;
      final d = devices.where((x) => x.id == _deviceId).firstOrNull;
      _option = d == null ? null : triggerOptionsFor(d).where((o) => o.matches(a.trigger)).firstOrNull;
      if (_option?.needsNumber ?? false) _number.text = '${a.trigger.value ?? ''}';
    }
    if (a.timeWindow case final w?) {
      _windowOn = true;
      _from = _parse(w.from);
      _to = _parse(w.to);
    }
    _otherConditions = Automation.withTimeWindow(a.conditions, null);
    for (final x in a.actions) {
      if (x.sceneId != null) _scenes.add(x.sceneId!);
      if (x.deviceId != null) _commands[x.deviceId!] = x.command!;
    }
  }

  Future<void> _pick(TimeOfDay initial, ValueChanged<TimeOfDay> set) async {
    final t = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t != null) setState(() => set(t));
  }

  Future<void> _save(Automation? existing) async {
    final l = AppLocalizations.of(context);
    final home = ref.read(currentHomeProvider);
    if (home == null || !_form.currentState!.validate()) return;

    AutomationTrigger? trigger;
    if (_kind == TriggerKind.schedule) {
      trigger = AutomationTrigger.schedule(at: _fmt(_at), days: (_days.toList()..sort()));
    } else if (_deviceId != null && _option != null) {
      final num? n = _option!.needsNumber ? num.tryParse(_number.text.replaceAll(',', '.')) : null;
      if (_option!.needsNumber && n == null) {
        setState(() => _error = l.automationNeedsValue);
        return;
      }
      trigger = AutomationTrigger.device(
        deviceId: _deviceId!,
        key: _option!.key,
        op: _option!.op,
        value: _option!.needsNumber ? n : _option!.value,
      );
    }
    if (trigger == null) {
      setState(() => _error = l.automationNeedsTrigger);
      return;
    }
    final actions = [
      for (final s in _scenes) AutomationAction.scene(s),
      for (final e in _commands.entries) AutomationAction.device(e.key, e.value),
    ];
    if (actions.isEmpty) {
      setState(() => _error = l.automationNeedsAction);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(homeRepositoryProvider).saveAutomation(Automation(
            id: existing?.id ?? '',
            homeId: home.id,
            name: _name.text.trim(),
            enabled: _enabled,
            trigger: trigger,
            conditions: Automation.withTimeWindow(_otherConditions, _windowOn ? TimeWindow(_fmt(_from), _fmt(_to)) : null),
            actions: actions,
          ));
      if (mounted) context.go(AppDestination.automations.path);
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
    final locale = Localizations.localeOf(context).toLanguageTag();
    final all = ref.watch(automationsProvider);
    final existing = widget.automationId == null ? null : all.where((a) => a.id == widget.automationId).firstOrNull;
    final devices = ref.watch(homeDevicesProvider).value ?? const <Device>[];
    if (widget.automationId != null && existing == null) {
      return PageScaffold(title: l.editAutomation, children: const [Center(child: CircularProgressIndicator())]);
    }
    _loadOnce(existing, devices);

    final scenes = ref.watch(scenesProvider);
    final rooms = {for (final r in ref.watch(roomsProvider)) r.id: r.name};
    final watchable = devices.where((d) => triggerOptionsFor(d).isNotEmpty).toList();
    final controllable = devices.where((d) => sceneOptionsFor(d).isNotEmpty).toList();
    final device = devices.where((d) => d.id == _deviceId).firstOrNull;

    Widget section(String title, List<Widget> children, {String? hint}) => Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: text.titleLarge),
                if (hint != null) ...[
                  const SizedBox(height: 4),
                  Text(hint, style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                ],
                const SizedBox(height: 16),
                ...children,
              ],
            ),
          ),
        );

    Widget timeButton(TimeOfDay t, ValueChanged<TimeOfDay> set, String label) => OutlinedButton.icon(
          onPressed: () => _pick(t, set),
          icon: const Icon(Icons.schedule),
          label: Text('$label ${_fmt(t)}'.trim()),
        );

    return PageScaffold(
      title: existing == null ? l.newAutomation : l.editAutomation,
      leading: IconButton(
        tooltip: l.cancel,
        onPressed: () => context.go(AppDestination.automations.path),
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
                children: [
                  TextFormField(
                    controller: _name,
                    decoration: InputDecoration(labelText: l.automationName),
                    validator: (v) => (v?.trim().isEmpty ?? true) ? l.nameRequired : null,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.automationEnabled),
                    value: _enabled,
                    onChanged: (v) => setState(() => _enabled = v),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        // ───────── KIEDY ─────────
        section(l.automationWhen, [
          SegmentedButton<TriggerKind>(
            segments: [
              ButtonSegment(value: TriggerKind.schedule, icon: const Icon(Icons.schedule), label: Text(l.triggerSchedule)),
              ButtonSegment(value: TriggerKind.device, icon: const Icon(Icons.sensors), label: Text(l.triggerDevice)),
            ],
            selected: {_kind},
            onSelectionChanged: (s) => setState(() => _kind = s.first),
          ),
          const SizedBox(height: 16),
          if (_kind == TriggerKind.schedule) ...[
            Align(alignment: Alignment.centerLeft, child: timeButton(_at, (t) => _at = t, l.atTime)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var d = 1; d <= 7; d++)
                  FilterChip(
                    label: Text(weekdayShort(d, locale)),
                    selected: _days.contains(d),
                    onSelected: (v) => setState(() => v ? _days.add(d) : _days.remove(d)),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(_days.isEmpty ? l.everyDayHint : '', style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
          ] else if (watchable.isEmpty)
            Text(l.noWatchableDevices)
          else ...[
            DropdownButtonFormField<String>(
              initialValue: device == null ? null : _deviceId,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.triggerDevice),
              items: [
                for (final d in watchable)
                  DropdownMenuItem(
                    value: d.id,
                    child: Text([d.name, ?rooms[d.roomId]].join(' · '), overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (id) => setState(() {
                _deviceId = id;
                _option = null;
                _number.clear();
              }),
            ),
            if (device != null) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final o in triggerOptionsFor(device))
                    ChoiceChip(
                      label: Text(triggerEventLabel(l, o.event)),
                      selected: _option?.event == o.event && _option?.key == o.key,
                      onSelected: (_) => setState(() => _option = o),
                    ),
                ],
              ),
              if (_option?.needsNumber ?? false) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: 220,
                  child: TextField(
                    controller: _number,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[-0-9.,]'))],
                    decoration: InputDecoration(
                      labelText: l.thresholdValue,
                      suffixText: triggerUnit(device, _option!.key),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ]),
        const SizedBox(height: 16),
        // ───────── WARUNEK ─────────
        section(l.automationCondition, [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.onlyBetweenToggle),
            value: _windowOn,
            onChanged: (v) => setState(() => _windowOn = v),
          ),
          if (_windowOn)
            Wrap(spacing: 8, runSpacing: 8, children: [
              timeButton(_from, (t) => _from = t, l.fromTime),
              timeButton(_to, (t) => _to = t, l.toTime),
            ]),
        ], hint: l.automationConditionHint),
        const SizedBox(height: 16),
        // ───────── CO ZROBIĆ ─────────
        section(l.automationDo, [
          if (scenes.isNotEmpty) ...[
            Text(l.runScenes, style: text.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final s in scenes)
                  FilterChip(
                    avatar: Icon(s.icon.icon, size: 18),
                    label: Text(s.name),
                    selected: _scenes.contains(s.id),
                    onSelected: (v) => setState(() => v ? _scenes.add(s.id) : _scenes.remove(s.id)),
                  ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          Text(l.controlDevices, style: text.titleSmall),
          const SizedBox(height: 4),
          if (controllable.isEmpty)
            Text(l.devicesEmptyBody)
          else
            for (final d in controllable)
              SceneActionRow(
                device: d,
                roomName: rooms[d.roomId],
                value: _commands[d.id],
                onChanged: (c) => setState(() => c == null ? _commands.remove(d.id) : _commands[d.id] = c),
              ),
        ]),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Semantics(liveRegion: true, child: Text(_error!, style: TextStyle(color: scheme.error))),
        ],
      ],
    );
  }
}
