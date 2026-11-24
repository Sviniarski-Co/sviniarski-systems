import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/device_control.dart';
import '../../data/home_context.dart';
import '../../data/home_repository.dart';
import '../../domain/device.dart';
import '../../domain/home.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shared/labels.dart';
import '../shell/page_scaffold.dart';
import '../shell/section_tabs.dart';

/// Uruchamia scenę z optymistycznym podglądem i komunikatem o wyniku.
Future<void> runSceneWithFeedback(BuildContext context, WidgetRef ref, Scene scene) async {
  final l = AppLocalizations.of(context);
  final devices = ref.read(homeDevicesProvider).value ?? const <Device>[];
  try {
    final r = await ref.read(deviceControlProvider).runScene(scene, devices);
    if (!context.mounted) return;
    if (r.failed == 0) {
      showSuccess(context, l.sceneRan(scene.name), icon: Icons.auto_awesome);
    } else {
      showError(context, l.sceneRanPartial(scene.name, r.failed, r.total));
    }
  } catch (_) {
    if (context.mounted) showError(context, l.genericError);
  }
}

class ScenesPage extends ConsumerWidget {
  const ScenesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final scenes = ref.watch(scenesProvider);
    final canManage = ref.watch(currentRoleProvider)?.canManage ?? false;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return PageScaffold(
      tabs: const SectionTabs.advanced(),
      title: l.scenesTitle,
      subtitle: l.scenesSubtitle,
      action: canManage
          ? FilledButton.icon(
              onPressed: () => context.go('/advanced/scenes/new'),
              icon: const Icon(Icons.add),
              label: Text(l.newScene),
            )
          : null,
      children: [
        if (scenes.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
              child: Column(
                children: [
                  Icon(Icons.auto_awesome, size: 48, color: scheme.primary),
                  const SizedBox(height: 16),
                  Text(l.scenesEmptyTitle, style: text.titleLarge, textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Text(l.scenesEmptyBody,
                      style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
                      textAlign: TextAlign.center),
                  if (canManage) ...[
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () => context.go('/advanced/scenes/new'),
                      icon: const Icon(Icons.add),
                      label: Text(l.newScene),
                    ),
                  ],
                ],
              ),
            ),
          )
        else
          SceneGrid(scenes: scenes, showMenu: canManage),
        const SizedBox(height: 24),
        // Sceny uruchamia się ręcznie; automatycznie — przez automatyzacje.
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(18),
            leading: Icon(Icons.bolt, color: scheme.primary, size: 32),
            title: Text(l.navRules, style: text.titleMedium),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(l.automationsSubtitle),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go(AppDestination.automations.path),
          ),
        ),
      ],
    );
  }
}

class SceneGrid extends StatelessWidget {
  const SceneGrid({super.key, required this.scenes, this.showMenu = false});
  final List<Scene> scenes;
  final bool showMenu;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      const gap = 14.0;
      final columns = (c.maxWidth / 230).floor().clamp(2, 5);
      final w = (c.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final s in scenes) SizedBox(width: w, child: SceneCard(scene: s, showMenu: showMenu)),
        ],
      );
    });
  }
}

class SceneCard extends ConsumerStatefulWidget {
  const SceneCard({super.key, required this.scene, this.showMenu = false});
  final Scene scene;
  final bool showMenu;

  @override
  ConsumerState<SceneCard> createState() => _SceneCardState();
}

class _SceneCardState extends ConsumerState<SceneCard> {
  bool _running = false;

  Future<void> _run() async {
    setState(() => _running = true);
    await runSceneWithFeedback(context, ref, widget.scene);
    if (mounted) setState(() => _running = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final tokens = Theme.of(context).extension<BrandTokens>()!;
    final s = widget.scene;
    final canControl = ref.watch(currentRoleProvider)?.canControl ?? true;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: canControl && !_running ? _run : null,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: tokens.isHighContrast
              ? null
              : BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      scheme.primary.withValues(alpha: 0.10),
                      scheme.surfaceContainerLowest,
                    ],
                  ),
                ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: _running
                        ? Padding(
                            padding: const EdgeInsets.all(12),
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: scheme.onPrimary),
                          )
                        : Icon(s.icon.icon, color: scheme.onPrimary),
                  ),
                  const Spacer(),
                  if (widget.showMenu)
                    PopupMenuButton<String>(
                      tooltip: l.editScene,
                      onSelected: (v) async {
                        if (v == 'edit') context.go('/advanced/scenes/${s.id}');
                        if (v == 'delete' &&
                            await confirmDialog(context, l.deleteSceneConfirm(s.name)) &&
                            context.mounted) {
                          await guarded(context, () => ref.read(homeRepositoryProvider).deleteScene(s.id));
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(value: 'edit', child: Text(l.editScene)),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(l.delete, style: TextStyle(color: scheme.error)),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(s.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              Text(l.sceneActionsCount(s.actions.length),
                  style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}
