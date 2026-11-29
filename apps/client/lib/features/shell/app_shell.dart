import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../core/settings/app_settings.dart';
import '../../data/remote_motion.dart';
import '../../l10n/gen/app_localizations.dart';
import '../assistant/assistant_controller.dart';
import '../assistant/assistant_panel.dart';
import '../history/live_activity_notice.dart';
import '../legal/terms_update.dart';
import 'accessibility_controls.dart';
import 'brand_mark.dart';
import 'update_notice.dart';
import '../account/user_panel.dart';

/// Breakpointy układu.
abstract final class Breakpoints {
  static const compact = 720.0; // poniżej: dolna nawigacja
  static const wide = 1180.0; // powyżej: rozwinięte boczne menu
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
    final current = AppDestination.fromLocation(location).menuItem;
    const menu = AppDestination.mainMenu;
    final assistantOpen = ref.watch(assistantProvider.select((s) => s.open));
    final reduceMotion = ref.watch(settingsProvider.select((s) => s.reduceMotion));
    final scheme = Theme.of(context).colorScheme;
    // Inny domownik czegoś użył — mała karta w prawym górnym rogu.
    listenForOthersActivity(ref, context);
    // Brama ruszona albo zatrzymana w innej aplikacji — kafelek od razu.
    listenForRemoteMotion(ref);

    void go(AppDestination d) => context.go(d.path);
    // Konto nie ma pozycji w menu — wtedy nic nie jest zaznaczone.
    final selected = menu.indexOf(current);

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
                  selectedIndex: selected < 0 ? null : selected,
                  onDestinationSelected: (i) => go(menu[i]),
                  labelType: width >= Breakpoints.wide
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.all,
                  destinations: [
                    for (final d in menu)
                      NavigationRailDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selectedIcon),
                        label: Text(d.label(l)),
                      ),
                  ],
                    ),
                    ),
                    // Panel użytkownika (pionowo): zdjęcie, nick, zębatka.
                    SizedBox(
                      width: width >= Breakpoints.wide ? 210 : 80,
                      child: UserPanel(large: width >= Breakpoints.wide),
                    ),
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
            const TermsUpdateWatcher(),
            const AppUpdateWatcher(),
          ],
        ),
      ),
      bottomNavigationBar: compact
          // NavigationBar musi mieć zaznaczoną pozycję — na stronie konta
          // (bez pozycji w menu) zaznaczenie jest niewidoczne.
          ? NavigationBar(
              selectedIndex: selected < 0 ? 0 : selected,
              onDestinationSelected: (i) => go(menu[i]),
              indicatorColor: selected < 0 ? Colors.transparent : null,
              labelBehavior: selected < 0
                  ? NavigationDestinationLabelBehavior.alwaysHide
                  : NavigationDestinationLabelBehavior.onlyShowSelected,
              destinations: [
                for (final d in menu)
                  NavigationDestination(
                    icon: Icon(d.icon),
                    selectedIcon: selected < 0
                        ? Icon(d.icon, color: scheme.onSurfaceVariant)
                        : Icon(d.selectedIcon),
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
          const AccessibilityMenuButton(),
          // Bez bocznego menu panel użytkownika trafia tutaj, poziomo.
          if (compact) ...[
            const SizedBox(width: 4),
            const UserPanel(axis: Axis.horizontal),
          ],
        ],
      ),
    );
  }
}
