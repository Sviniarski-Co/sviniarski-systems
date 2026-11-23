import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_repository.dart';
import '../../core/router.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/gen/app_localizations.dart';
import '../assistant/assistant_controller.dart';
import '../assistant/assistant_panel.dart';
import 'accessibility_controls.dart';
import 'brand_mark.dart';
import '../account/user_panel.dart';
import '../account/user_avatar.dart';
import '../../data/account_repository.dart';

/// Breakpointy układu.
abstract final class Breakpoints {
  static const compact = 720.0; // poniżej: dolna nawigacja
  static const wide = 1180.0; // powyżej: pełny pasek dostępności w navbarze
}

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < Breakpoints.compact;
    final current = AppDestination.fromLocation(location);
    final assistantOpen = ref.watch(assistantProvider.select((s) => s.open));
    final reduceMotion = ref.watch(settingsProvider.select((s) => s.reduceMotion));
    final scheme = Theme.of(context).colorScheme;

    void go(AppDestination d) => context.go(d.path);

    final body = Column(
      children: [
        _TopBar(width: width),
        Divider(height: 1, color: scheme.outlineVariant),
        Expanded(
          child: Row(
            children: [
              if (!compact) ...[
                Column(
                  children: [
                    Expanded(
                      child: NavigationRail(
                  extended: width >= Breakpoints.wide,
                  minExtendedWidth: 210,
                  selectedIndex: current.index,
                  onDestinationSelected: (i) => go(AppDestination.values[i]),
                  labelType: width >= Breakpoints.wide
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.all,
                  destinations: [
                    for (final d in AppDestination.values)
                      NavigationRailDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selectedIcon),
                        label: Text(d.label(l)),
                      ),
                  ],
                    ),
                    ),
                    // Panel użytkownika: zdjęcie, nick → ustawienia konta.
                    UserPanel(extended: width >= Breakpoints.wide),
                  ],
                ),
                VerticalDivider(width: 1, color: scheme.outlineVariant),
              ],
              Expanded(child: child),
            ],
          ),
        ),
      ],
    );

    // Przy starcie okno może mieć szerokość 0 – rozmiar nigdy nie może być ujemny.
    final panelWidth = compact ? math.max(0.0, width - 24) : 400.0;
    final panelHeight = compact
        ? MediaQuery.sizeOf(context).height * 0.72
        : (MediaQuery.sizeOf(context).height - 180).clamp(320.0, 600.0);

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            body,
            Positioned(
              right: 12,
              bottom: 92,
              child: IgnorePointer(
                ignoring: !assistantOpen,
                child: AnimatedSlide(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  offset: assistantOpen ? Offset.zero : const Offset(0, 0.06),
                  child: AnimatedOpacity(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    opacity: assistantOpen ? 1 : 0,
                    child: SizedBox(
                      width: panelWidth,
                      height: panelHeight,
                      child: assistantOpen
                          ? const AssistantPanel()
                          : const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),
            const Positioned(right: 16, bottom: 16, child: AssistantBubble()),
          ],
        ),
      ),
      bottomNavigationBar: compact
          ? NavigationBar(
              selectedIndex: current.index,
              onDestinationSelected: (i) => go(AppDestination.values[i]),
              labelBehavior:
                  NavigationDestinationLabelBehavior.onlyShowSelected,
              destinations: [
                for (final d in AppDestination.values)
                  NavigationDestination(
                    icon: Icon(d.icon),
                    selectedIcon: Icon(d.selectedIcon),
                    label: d.label(l),
                  ),
              ],
            )
          : null,
    );
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar({required this.width});
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final wide = width >= Breakpoints.wide;
    final compact = width < Breakpoints.compact;

    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Semantics(
            header: true,
            child: BrandMark(size: compact ? 34 : 42),
          ),
          const Spacer(),
          if (wide)
            const AccessibilityToolbar()
          else ...[
            IconButton(
              tooltip: l.a11yTitle,
              icon: const Icon(Icons.accessibility_new),
              onPressed: () => _openA11ySheet(context),
            ),
            const LanguageMenuButton(),
          ],
          const SizedBox(width: 8),
          const _UserMenu(),
        ],
      ),
    );
  }

  void _openA11ySheet(BuildContext context) {
    final l = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.a11yTitle,
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 16),
              const AccessibilityPanel(),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserMenu extends ConsumerWidget {
  const _UserMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final auth = ref.watch(authRepositoryProvider);
    final user = auth.currentUser;
    final scheme = Theme.of(context).colorScheme;
    final profile = ref.watch(profileProvider).value;
    if (user == null) return const SizedBox.shrink();
    final label = profile?.label ?? user.greetingName;

    return PopupMenuButton<String>(
      tooltip: user.email,
      onSelected: (v) {
        if (v == 'settings') context.go(AppDestination.settings.path);
        if (v == 'logout') auth.signOut();
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          enabled: false,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: UserAvatar(label: label, url: profile?.avatarUrl, radius: 18),
            title: Text(label, style: TextStyle(color: scheme.onSurface, fontWeight: FontWeight.w700)),
            subtitle: Text(user.email, style: TextStyle(color: scheme.onSurfaceVariant)),
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'settings',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.tune),
            title: Text(l.navSettings),
          ),
        ),
        PopupMenuItem(
          value: 'logout',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.logout),
            title: Text(l.signOut),
          ),
        ),
      ],
      child: UserAvatar(label: label, url: profile?.avatarUrl),
    );
  }
}
