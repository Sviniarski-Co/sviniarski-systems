import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/login_page.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/integrations/integrations_page.dart';
import '../features/settings/settings_page.dart';
import '../features/shell/app_shell.dart';
import '../features/shell/coming_soon_page.dart';
import '../l10n/gen/app_localizations.dart';
import 'auth/auth_repository.dart';

/// Główne sekcje aplikacji – używane przez nawigację i asystenta.
enum AppDestination {
  dashboard('/', Icons.space_dashboard_outlined, Icons.space_dashboard),
  rooms('/rooms', Icons.meeting_room_outlined, Icons.meeting_room),
  devices('/devices', Icons.devices_other_outlined, Icons.devices_other),
  automations('/automations', Icons.auto_mode_outlined, Icons.auto_mode),
  integrations('/integrations', Icons.hub_outlined, Icons.hub),
  settings('/settings', Icons.tune_outlined, Icons.tune);

  const AppDestination(this.path, this.icon, this.selectedIcon);
  final String path;
  final IconData icon;
  final IconData selectedIcon;

  String label(AppLocalizations l) => switch (this) {
        dashboard => l.navDashboard,
        rooms => l.navRooms,
        devices => l.navDevices,
        automations => l.navAutomations,
        integrations => l.navIntegrations,
        settings => l.navSettings,
      };

  static AppDestination fromLocation(String location) {
    for (final d in values.reversed) {
      if (d != dashboard && location.startsWith(d.path)) return d;
    }
    return dashboard;
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authRepositoryProvider);

  NoTransitionPage<void> page(Widget child) => NoTransitionPage(child: child);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: auth,
    redirect: (context, state) {
      final loggedIn = auth.currentUser != null;
      final onLogin = state.matchedLocation == '/login';
      if (!loggedIn) return onLogin ? null : '/login';
      if (onLogin) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (_, _) => page(const DashboardPage()),
          ),
          GoRoute(
            path: '/rooms',
            pageBuilder: (_, _) =>
                page(const ComingSoonPage(destination: AppDestination.rooms)),
          ),
          GoRoute(
            path: '/devices',
            pageBuilder: (_, _) =>
                page(const ComingSoonPage(destination: AppDestination.devices)),
          ),
          GoRoute(
            path: '/automations',
            pageBuilder: (_, _) => page(
                const ComingSoonPage(destination: AppDestination.automations)),
          ),
          GoRoute(
            path: '/integrations',
            pageBuilder: (_, _) => page(const IntegrationsPage()),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (_, _) => page(const SettingsPage()),
          ),
        ],
      ),
    ],
  );
});
