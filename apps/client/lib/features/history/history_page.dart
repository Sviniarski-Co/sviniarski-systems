import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/auth/auth_repository.dart';
import '../../data/home_context.dart';
import '../../domain/activity.dart';
import '../../domain/device.dart';
import '../../domain/home.dart';
import '../../l10n/gen/app_localizations.dart';
import '../account/user_avatar.dart';
import '../shell/page_scaffold.dart';
import 'activity_text.dart';

/// Historia domu z ostatnich 7 dni: kto, co, kiedy.
/// Akcje (polecenia, sceny), stany (otwarte/zamknięte, włączone/wyłączone…)
/// i zmiany ustawień — bez temperatur i wykresów.
class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

enum _Tab { devices, people }

class _HistoryPageState extends ConsumerState<HistoryPage> {
  static const _pageSize = 100;
  _Tab _tab = _Tab.devices;
  ActivityCategory? _filter;
  int _shown = _pageSize;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final events = ref.watch(activityProvider);
    final devices = {for (final d in ref.watch(homeDevicesProvider).value ?? const <Device>[]) d.id: d};
    final members = {for (final m in ref.watch(membersProvider).value ?? const <Member>[]) m.userId: m};
    final me = ref.watch(authRepositoryProvider).currentUser?.id;

    Widget chip(String label, ActivityCategory? value) => ChoiceChip(
          label: Text(label),
          selected: _filter == value,
          onSelected: (_) => setState(() {
            _filter = value;
            _shown = _pageSize;
          }),
        );

    final tabs = SegmentedButton<_Tab>(
      showSelectedIcon: false,
      segments: [
        ButtonSegment(value: _Tab.devices, icon: const Icon(Icons.devices_other_outlined), label: Text(l.navDevices)),
        ButtonSegment(value: _Tab.people, icon: const Icon(Icons.group_outlined), label: Text(l.historyTabUsers)),
      ],
      selected: {_tab},
      onSelectionChanged: (s) => setState(() {
        _tab = s.first;
        _shown = _pageSize;
      }),
    );

    final filters = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        chip(l.filterAll, null),
        chip(l.historyFilterActions, ActivityCategory.action),
        chip(l.historyFilterStates, ActivityCategory.state),
        chip(l.historyFilterChanges, ActivityCategory.change),
      ],
    );

    return PageScaffold(
      title: l.navHistory,
      subtitle: l.historySubtitle,
      children: [
        Align(alignment: Alignment.centerLeft, child: tabs),
        const SizedBox(height: 16),
        // Podział na akcje / stany / zmiany ma sens tylko dla urządzeń.
        if (_tab == _Tab.devices) ...[filters, const SizedBox(height: 20)],
        events.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(48),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text(l.genericError),
          data: (activity) {
            final people = _tab == _Tab.people;
            final all = collapseBursts(activity.events).where((e) => e.isAboutPeople == people);
            final list = (people || _filter == null ? all : all.where((e) => e.category == _filter)).toList();
            if (list.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Column(
                  children: [
                    Icon(Icons.history, size: 48, color: Theme.of(context).colorScheme.outline),
                    const SizedBox(height: 12),
                    Text(l.historyEmpty, textAlign: TextAlign.center),
                  ],
                ),
              );
            }
            final visible = list.take(_shown).toList();
            final children = <Widget>[];
            DateTime? day;
            for (final e in visible) {
              final d = DateUtils.dateOnly(e.createdAt);
              if (d != day) {
                day = d;
                children.add(_DayHeader(day: d));
              }
              children.add(_EventRow(event: e, devices: devices, members: members, me: me));
            }
            if (list.length > _shown) {
              children.add(Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Center(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _shown += _pageSize),
                    child: Text(l.historyShowMore),
                  ),
                ),
              ));
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
          },
        ),
      ],
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.day});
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
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Semantics(
        header: true,
        child: Text(label, style: Theme.of(context).textTheme.titleMedium),
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({
    required this.event,
    required this.devices,
    required this.members,
    required this.me,
  });

  final ActivityEvent event;
  final Map<String, Device> devices;
  final Map<String, Member> members;
  final String? me;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final e = event;
    final member = members[e.actorId];
    final who = e.actorId == null
        ? l.historySystem
        : member?.label ?? l.historySomeone;
    final time = DateFormat.Hm(Localizations.localeOf(context).toLanguageTag()).format(e.createdAt);
    final description = describeActivity(l, e, devices);
    final deviceExists = e.deviceId != null && devices.containsKey(e.deviceId);

    final color = switch (e.category) {
      ActivityCategory.action => scheme.primary,
      ActivityCategory.state => scheme.tertiary,
      ActivityCategory.change => scheme.secondary,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: deviceExists ? () => context.go('/devices/${e.deviceId}') : null,
        child: Semantics(
          label: '$time, $who: $description',
          excludeSemantics: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(activityIcon(e, devices), color: color, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(description, style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (e.actorId != null) ...[
                            UserAvatar(label: who, url: member?.avatarUrl, radius: 9),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            child: Text(
                              e.actorId != null && e.actorId == me ? '$who ${l.you}' : who,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(time, style: text.titleSmall?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
