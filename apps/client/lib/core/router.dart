import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/account_step_pages.dart';
import '../features/auth/login_page.dart';
import '../features/automations/automation_editor_page.dart';
import '../features/automations/automations_page.dart';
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

/// Sekcje aplikacji – używane przez nawigację i asystenta.
///
/// Menu główne: Pulpit · Urządzenia · Zaawansowane · Historia · Ustawienia.
/// „Zaawansowane” ma podmenu: Sceny · Integracje · Automatyzacje,
/// a Pokoje są zakładką w Urządzeniach.
enum AppDestination {
  dashboard('/', Icons.space_dashboard_outlined, Icons.space_dashboard),
  devices('/devices', Icons.devices_other_outlined, Icons.devices_other),
  rooms('/rooms', Icons.meeting_room_outlined, Icons.meeting_room),
  advanced('/advanced', Icons.construction_outlined, Icons.construction),
  scenes('/advanced/scenes', Icons.auto_awesome_outlined, Icons.auto_awesome),
  integrations('/advanced/integrations', Icons.hub_outlined, Icons.hub),
  automations('/advanced/automations', Icons.bolt_outlined, Icons.bolt),
  history('/history', Icons.history_outlined, Icons.history),
  settings('/settings', Icons.settings_outlined, Icons.settings);

  const AppDestination(this.path, this.icon, this.selectedIcon);
  final String path;
  final IconData icon;
  final IconData selectedIcon;

  /// Pozycje menu głównego (pasek boczny / dolny).
  static const mainMenu = [dashboard, devices, advanced, history, settings];

  /// Podmenu „Zaawansowane”.
  static const advancedMenu = [scenes, integrations, automations];

  /// Zakładki w „Urządzeniach”.
  static const devicesMenu = [devices, rooms];

  /// Pozycja menu głównego, do której należy ta sekcja.
  AppDestination get menuItem => switch (this) {
        rooms => devices,
        scenes || integrations || automations => advanced,
        _ => this,
      };

  String label(AppLocalizations l) => switch (this) {
        dashboard => l.navDashboard,
        devices => l.navDevices,
        rooms => l.navRooms,
        advanced => l.navAdvanced,
        scenes => l.navAutomations,
        integrations => l.navIntegrations,
        automations => l.navRules,
        history => l.navHistory,
        settings => l.navSettings,
      };

  /// Najdłuższa pasująca ścieżka (np. /advanced/scenes → Sceny, nie Zaawansowane).
  static AppDestination fromLocation(String location) {
    AppDestination best = dashboard;
    for (final d in values) {
      if (d == dashboard) continue;
      if ((location == d.path || location.startsWith('${d.path}/')) && d.path.length > best.path.length) {
        best = d;
      }
    }
    return best;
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
      // Link „Nie pamiętam hasła” z e-maila: najpierw nowe hasło.
      if (auth.passwordRecovery) return loc == ResetPasswordPage.path ? null : ResetPasswordPage.path;
      if (loc == ResetPasswordPage.path) return loggedIn ? '/' : '/login';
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
      GoRoute(path: ResetPasswordPage.path, builder: (_, _) => const ResetPasswordPage()),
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
          // Zaawansowane: bez własnej strony — od razu pierwsza zakładka.
          GoRoute(path: '/advanced', redirect: (_, _) => AppDestination.scenes.path),
          GoRoute(
            path: '/advanced/scenes',
            pageBuilder: (_, _) => page(const ScenesPage()),
          ),
          GoRoute(
            path: '/advanced/scenes/new',
            pageBuilder: (_, _) => page(const SceneEditorPage()),
          ),
          GoRoute(
            path: '/advanced/scenes/:id',
            pageBuilder: (_, s) => page(SceneEditorPage(sceneId: s.pathParameters['id'])),
          ),
          GoRoute(
            path: '/advanced/integrations',
            pageBuilder: (_, _) => page(const IntegrationsPage()),
          ),
          GoRoute(
            path: '/advanced/automations',
            pageBuilder: (_, _) => page(const AutomationsPage()),
          ),
          GoRoute(
            path: '/advanced/automations/new',
            pageBuilder: (_, _) => page(const AutomationEditorPage()),
          ),
          GoRoute(
            path: '/advanced/automations/:id',
            pageBuilder: (_, s) => page(AutomationEditorPage(automationId: s.pathParameters['id'])),
          ),
          // Stare adresy (zakładki, powrót z OAuth integracji) — z zachowaniem parametrów.
          GoRoute(path: '/automations', redirect: (_, _) => AppDestination.scenes.path),
          GoRoute(
            path: '/automations/scene/:id',
            redirect: (_, s) => '/advanced/scenes/${s.pathParameters['id']}',
          ),
          GoRoute(
            path: '/integrations',
            redirect: (_, s) => Uri(path: AppDestination.integrations.path, query: s.uri.hasQuery ? s.uri.query : null).toString(),
          ),
          GoRoute(
            path: '/history',
            pageBuilder: (_, _) => page(const HistoryPage()),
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
