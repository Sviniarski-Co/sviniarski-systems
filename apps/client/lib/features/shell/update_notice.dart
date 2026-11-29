import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/update/app_update.dart';
import '../../l10n/gen/app_localizations.dart';

/// Otwiera instalator nowej wersji w przeglądarce (Windows: plik .exe,
/// Android: plik .apk, macOS: archiwum .zip).
Future<void> openAppUpdate(AppUpdate update) =>
    launchUrl(update.url, mode: LaunchMode.externalApplication);

/// Sprawdza aktualizacje przy starcie i co kilka godzin (aplikacja na
/// komputerze bywa otwarta całymi dniami). O każdej nowej wersji mówi raz.
class AppUpdateWatcher extends ConsumerStatefulWidget {
  const AppUpdateWatcher({super.key});

  static const recheckEvery = Duration(hours: 6);

  @override
  ConsumerState<AppUpdateWatcher> createState() => _AppUpdateWatcherState();
}

class _AppUpdateWatcherState extends ConsumerState<AppUpdateWatcher> {
  Timer? _timer;
  int _announced = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(AppUpdateWatcher.recheckEvery, (_) => ref.invalidate(appUpdateProvider));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _announce(AppUpdate update) {
    if (update.build <= _announced) return;
    _announced = update.build;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final l = AppLocalizations.of(context);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(l.updateAvailable(update.label)),
          duration: const Duration(seconds: 20),
          showCloseIcon: true,
          action: SnackBarAction(label: l.updateDownload, onPressed: () => openAppUpdate(update)),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final update = ref.watch(appUpdateProvider).value;
    if (update != null) _announce(update);
    return const SizedBox.shrink();
  }
}

/// Wiersz w „O aplikacji”: nowa wersja z przyciskiem pobierania.
class AppUpdateTile extends ConsumerWidget {
  const AppUpdateTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final update = ref.watch(appUpdateProvider).value;
    if (update == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(l.updateAvailable(update.label)),
          FilledButton.icon(
            onPressed: () => openAppUpdate(update),
            icon: const Icon(Icons.download),
            label: Text(l.updateDownload),
          ),
        ],
      ),
    );
  }
}
