import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../l10n/gen/app_localizations.dart';

/// Podmenu sekcji: zakładki nad tytułem strony
/// (Zaawansowane: Sceny · Integracje · Automatyzacje; Urządzenia: Urządzenia · Pokoje).
class SectionTabs extends StatelessWidget {
  const SectionTabs(this.items, {super.key});

  const SectionTabs.advanced({super.key}) : items = AppDestination.advancedMenu;
  const SectionTabs.devices({super.key}) : items = AppDestination.devicesMenu;

  final List<AppDestination> items;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final current = AppDestination.fromLocation(GoRouterState.of(context).matchedLocation);
    return Semantics(
      container: true,
      label: items.first.menuItem.label(l),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SegmentedButton<AppDestination>(
          showSelectedIcon: false,
          segments: [
            for (final d in items)
              ButtonSegment(value: d, icon: Icon(current == d ? d.selectedIcon : d.icon), label: Text(d.label(l))),
          ],
          selected: {if (items.contains(current)) current},
          emptySelectionAllowed: true,
          onSelectionChanged: (s) {
            if (s.isNotEmpty) context.go(s.first.path);
          },
        ),
      ),
    );
  }
}
