import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../data/home_context.dart';
import '../../data/motion_state.dart';
import '../../domain/activity.dart';
import '../../domain/device.dart';
import '../../domain/home.dart';
import '../../l10n/gen/app_localizations.dart';
import '../history/activity_text.dart';
import '../shared/labels.dart';

/// Historia jednego urządzenia po dotknięciu kafelka: działania (kto i kiedy
/// wysłał polecenie) i — gdy urządzenie ma czujnik — zmiany jego stanów.
Future<void> showDeviceHistory(BuildContext context, Device device) {
  final wide = MediaQuery.sizeOf(context).width >= 700;
  if (wide) {
    return showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 640),
          child: DeviceHistory(device: device),
        ),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.75,
      child: DeviceHistory(device: device),
    ),
  );
}

/// Wpisy historii jednego urządzenia (i jego czujników), najnowsze pierwsze.
({List<ActivityEvent> actions, List<ActivityEvent> states}) deviceHistory(
  Iterable<ActivityEvent> events,
  String deviceId,
  Set<String> sensorIds,
) {
  final actions = <ActivityEvent>[];
  final states = <ActivityEvent>[];
  ActivityEvent? lastState;
  for (final e in events) {
    if (e.kind == 'command' && e.deviceId == deviceId) {
      actions.add(e);
    } else if ((e.kind == 'state_changed' || e.kind == 'online_changed') &&
        (e.deviceId == deviceId || sensorIds.contains(e.deviceId))) {
      // Ten sam stan zgłoszony przez bramę i jej czujnik = jeden wpis.
      final dup = lastState != null &&
          lastState.kind == e.kind &&
          lastState.str('key') == e.str('key') &&
          lastState.payload['value'] == e.payload['value'] &&
          lastState.deviceId != e.deviceId &&
          lastState.createdAt.difference(e.createdAt).abs() < const Duration(seconds: 30);
      if (!dup) states.add(e);
      lastState = e;
    }
  }
  // Serię ruchów suwakiem zwijamy do ostatniej wartości, ale każdy impuls
  // bramy („Krok”) zostaje osobnym wpisem — liczy się każde naciśnięcie.
  const sliders = {'set_brightness', 'set_position', 'set_color'};
  final kept = <ActivityEvent>[];
  for (final e in actions) {
    final prev = kept.lastOrNull;
    if (prev != null && sliders.contains(e.payload['kind']) && prev.sameBurstAs(e)) continue;
    kept.add(e);
  }
  return (actions: kept, states: states);
}

class DeviceHistory extends ConsumerWidget {
  const DeviceHistory({super.key, required this.device});
  final Device device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final links = ref.watch(deviceLinksProvider);
    final sensors = links.sensorsOf(device.id);
    final activity = ref.watch(activityProvider);
    final members = {for (final m in ref.watch(membersProvider).value ?? const <Member>[]) m.userId: m};
    final history = deviceHistory(
      activity.value?.events ?? const [],
      device.id,
      {for (final s in sensors) s.id},
    );
    final hasSensor = sensors.isNotEmpty || device.hasSensor || device.type == DeviceType.sensor || history.states.isNotEmpty;

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(device.name, style: text.titleLarge, maxLines: 2, overflow: TextOverflow.ellipsis),
                Text(l.historySubtitle, style: text.bodySmall),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              context.go('/devices/${device.id}');
            },
            icon: const Icon(Icons.insights_outlined),
            label: Text(l.details),
          ),
        ],
      ),
    );

    Widget list(List<ActivityEvent> events) {
      if (activity.isLoading && events.isEmpty) return const Center(child: CircularProgressIndicator());
      if (events.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l.tileHistoryEmpty, textAlign: TextAlign.center),
          ),
        );
      }
      final children = <Widget>[];
      DateTime? day;
      for (final e in events.take(200)) {
        final d = DateUtils.dateOnly(e.createdAt);
        if (d != day) {
          day = d;
          children.add(_Day(day: d));
        }
        children.add(_Entry(event: e, members: members));
      }
      return ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 16), children: children);
    }

    if (!hasSensor) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [header, Expanded(child: list(history.actions))],
      );
    }
    return DefaultTabController(
      length: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          TabBar(tabs: [Tab(text: l.tileHistoryActions), Tab(text: l.tileHistoryStates)]),
          Expanded(
            child: TabBarView(children: [list(history.actions), list(history.states)]),
          ),
        ],
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.day});
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final today = DateUtils.dateOnly(DateTime.now());
    final locale = Localizations.localeOf(context).toLanguageTag();
    final label = day == today
        ? l.historyToday
        : day == today.subtract(const Duration(days: 1))
            ? l.historyYesterday
            : toBeginningOfSentenceCase(DateFormat.MMMMEEEEd(locale).format(day));
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 6),
      child: Semantics(header: true, child: Text(label, style: Theme.of(context).textTheme.titleSmall)),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.event, required this.members});
  final ActivityEvent event;
  final Map<String, Member> members;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final e = event;
    final time = DateFormat.Hms(Localizations.localeOf(context).toLanguageTag()).format(e.createdAt);
    final value = e.payload['value'] == true;
    final (String label, IconData icon, Color color) = switch (e.kind) {
      'command' => (
          commandLabel(l, DeviceCommand.fromJson(Map<String, dynamic>.from(e.payload))) +
              (e.str('via') == 'assistant' ? ' (${l.historyAssistant})' : ''),
          Icons.touch_app_outlined,
          scheme.primary,
        ),
      'online_changed' => (
          value ? l.historyOnline : l.historyOffline,
          value ? Icons.wifi : Icons.wifi_off,
          value ? scheme.tertiary : scheme.error,
        ),
      _ => switch (e.str('key')) {
          'closed' => (
              value ? l.stateClosed : l.stateOpen,
              value ? Icons.lock_outline : Icons.lock_open_outlined,
              value ? const Color(0xFF2E8B57) : scheme.primary,
            ),
          'on' => (value ? l.deviceOn : l.deviceOff, Icons.power_settings_new, value ? scheme.primary : scheme.outline),
          'detected' => (value ? l.detectedYes : l.detectedNo, Icons.sensors, value ? scheme.error : scheme.tertiary),
          _ => ('${e.str('key')}: $value', Icons.history, scheme.secondary),
        },
    };
    final who = e.actorId == null ? l.historySystem : members[e.actorId]?.label ?? l.historySomeone;
    return Semantics(
      label: '$time, $who: $label',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                  Text(who, style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
            Text(time, style: text.labelMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
          ],
        ),
      ),
    );
  }
}
