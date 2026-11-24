import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/router.dart';
import '../../data/home_context.dart';
import '../../data/home_repository.dart';
import '../../domain/automation.dart';
import '../../domain/device.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shared/labels.dart';
import '../shell/page_scaffold.dart';
import '../shell/section_tabs.dart';
import 'automation_labels.dart';

/// Zaawansowane → Automatyzacje: reguły „jeśli → to” domu.
class AutomationsPage extends ConsumerWidget {
  const AutomationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final list = ref.watch(automationsProvider);
    final devices = ref.watch(homeDevicesProvider).value ?? const <Device>[];
    final canManage = ref.watch(currentRoleProvider)?.canManage ?? false;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    void create() => context.go('${AppDestination.automations.path}/new');

    return PageScaffold(
      tabs: const SectionTabs.advanced(),
      title: l.navRules,
      subtitle: l.automationsSubtitle,
      action: canManage
          ? FilledButton.icon(onPressed: create, icon: const Icon(Icons.add), label: Text(l.newAutomation))
          : null,
      children: [
        if (list.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
              child: Column(
                children: [
                  Icon(Icons.bolt, size: 48, color: scheme.primary),
                  const SizedBox(height: 16),
                  Text(l.automationsEmptyTitle, style: text.titleLarge, textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Text(l.automationsEmptyBody,
                      style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant), textAlign: TextAlign.center),
                  if (canManage) ...[
                    const SizedBox(height: 24),
                    FilledButton.icon(onPressed: create, icon: const Icon(Icons.add), label: Text(l.newAutomation)),
                  ],
                ],
              ),
            ),
          )
        else
          for (final a in list) ...[
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                leading: Icon(
                  a.trigger.kind == TriggerKind.schedule ? Icons.schedule : Icons.sensors,
                  color: a.enabled ? scheme.primary : scheme.onSurfaceVariant,
                ),
                title: Text(a.name),
                subtitle: Text([
                  automationSummary(l, a, devices, locale),
                  if (a.timeWindow case final w?) l.onlyBetween(w.from, w.to),
                  if (a.lastRunAt case final t?) l.lastRun(DateFormat.yMd(locale).add_Hm().format(t)),
                ].join('\n')),
                isThreeLine: a.timeWindow != null || a.lastRunAt != null,
                onTap: canManage ? () => context.go('${AppDestination.automations.path}/${a.id}') : null,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: a.enabled,
                      onChanged: canManage
                          ? (v) => ref.read(homeRepositoryProvider).setAutomationEnabled(a.id, v).catchError((_) {
                                if (context.mounted) showError(context, l.genericError);
                              })
                          : null,
                    ),
                    if (canManage)
                      PopupMenuButton<String>(
                        tooltip: l.more,
                        onSelected: (v) async {
                          if (v == 'edit') context.go('${AppDestination.automations.path}/${a.id}');
                          if (v == 'delete' && await _confirmDelete(context, a.name)) {
                            await ref.read(homeRepositoryProvider).deleteAutomation(a.id);
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(value: 'edit', child: Text(l.edit)),
                          PopupMenuItem(value: 'delete', child: Text(l.delete)),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        const SizedBox(height: 8),
        Text(l.automationsCloudNote, style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
      ],
    );
  }

  Future<bool> _confirmDelete(BuildContext context, String name) async {
    final l = AppLocalizations.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l.deleteAutomationTitle),
            content: Text(l.deleteAutomationBody(name)),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.delete)),
            ],
          ),
        ) ??
        false;
  }
}
