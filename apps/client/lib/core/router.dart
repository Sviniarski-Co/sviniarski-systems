import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/account_step_pages.dart';
import '../features/auth/login_page.dart';
import '../features/auth/two_factor_page.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/devices/device_detail_page.dart';
import '../features/devices/devices_page.dart';
import '../features/rooms/room_page.dart';
import '../features/rooms/rooms_page.dart';
import '../features/scenes/scene_editor_page.dart';
import '../features/scenes/scenes_page.dart';
import '../features/history/history_page.dart';
import '../features/integrations/integrations_page.dart';
import '../features/legal/terms_page.dart';
import '../features/settings/settings_page.dart';
import '../features/shell/app_shell.dart';
import '../l10n/gen/app_localizations.dart';
import 'auth/auth_repository.dart';

/// Główne sekcje aplikacji – używane przez nawigację i asystenta.
enum AppDestination {
  dashboard('/', Icons.space_dashboard_outlined, Icons.space_dashboard),
  rooms('/rooms', Icons.meeting_room_outlined, Icons.meeting_room),
  devices('/devices', Icons.devices_other_outlined, Icons.devices_other),
  automations('/automations', Icons.auto_awesome_outlined, Icons.auto_awesome),
  history('/history', Icons.history_outlined, Icons.history),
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
        history => l.navHistory,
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
      // Regulamin jest dostępny zawsze, także przed zalogowaniem.
      if (state.matchedLocation == TermsPage.path) return null;
      final loggedIn = auth.currentUser != null;
      final loc = state.matchedLocation;
      final onLogin = loc == '/login';
      // Hasło (albo Google/Facebook/Microsoft) przyjęte, ale konto ma 2FA:
      // przy każdym logowaniu najpierw kod z aplikacji.
      if (auth.needsSecondFactor) return loc == '/2fa' ? null : '/2fa';
      // Potem kroki konta: połączenie nowej platformy hasłem, ustawienie hasła.
      final step = auth.accountStep;
      if (step != null) {
        final target = switch (step.kind) {
          AccountStepKind.checking => AccountStepPage.checkingPath,
          AccountStepKind.confirmLink => LinkAccountPage.path,
          AccountStepKind.createPassword => CreatePasswordPage.path,
        };
        return loc == target ? null : target;
      }
      const stepPages = ['/2fa', AccountStepPage.checkingPath, LinkAccountPage.path, CreatePasswordPage.path];
      if (stepPages.contains(loc)) return loggedIn ? '/' : '/login';
      if (!loggedIn) return onLogin ? null : '/login';
      if (onLogin) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/2fa', builder: (_, _) => const TwoFactorPage()),
      GoRoute(path: AccountStepPage.checkingPath, builder: (_, _) => const AccountStepPage()),
      GoRoute(path: LinkAccountPage.path, builder: (_, _) => const LinkAccountPage()),
      GoRoute(path: CreatePasswordPage.path, builder: (_, _) => const CreatePasswordPage()),
      GoRoute(path: TermsPage.path, builder: (_, _) => const TermsPage()),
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
            pageBuilder: (_, _) => page(const RoomsPage()),
          ),
          GoRoute(
            path: '/rooms/:id',
            pageBuilder: (_, s) => page(RoomPage(roomId: s.pathParameters['id']!)),
          ),
          GoRoute(
            path: '/devices',
            pageBuilder: (_, _) => page(const DevicesPage()),
          ),
          GoRoute(
            path: '/devices/:id',
            pageBuilder: (_, s) => page(DeviceDetailPage(deviceId: s.pathParameters['id']!)),
          ),
          GoRoute(
            path: '/automations',
            pageBuilder: (_, _) => page(const ScenesPage()),
          ),
          GoRoute(
            path: '/automations/scene/new',
            pageBuilder: (_, _) => page(const SceneEditorPage()),
          ),
          GoRoute(
            path: '/automations/scene/:id',
            pageBuilder: (_, s) => page(SceneEditorPage(sceneId: s.pathParameters['id'])),
          ),
          GoRoute(
            path: '/history',
            pageBuilder: (_, _) => page(const HistoryPage()),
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
