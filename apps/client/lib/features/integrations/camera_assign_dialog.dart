import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/auth/auth_repository.dart';
import '../../data/home_context.dart';
import '../../data/home_repository.dart';
import '../../data/hub_client.dart';
import '../../domain/integration.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shared/labels.dart';

/// Czy zalogowany użytkownik jest instalatorem (administratorem platformy).
final platformAdminProvider = FutureProvider<bool>((ref) {
  ref.watch(authUserIdProvider);
  return ref.watch(homeRepositoryProvider).isPlatformAdmin();
});

/// Klient łączy swoje konto Imou: strona logowania Imou, potem powrót do aplikacji.
Future<void> connectImou(BuildContext context, WidgetRef ref) async {
  final l = AppLocalizations.of(context);
  final homeId = ref.read(currentHomeProvider)?.id ?? '';
  final redirect = kIsWeb
      ? Uri.base.replace(fragment: '/advanced/integrations', queryParameters: {}).toString()
      : 'sviniarski://integrations';
  try {
    final url = await ref.read(homeRepositoryProvider).oauthUrl(IntegrationProvider.imou, homeId: homeId, redirect: redirect);
    if (url != null) await launchUrl(url, webOnlyWindowName: '_self');
  } on HubException catch (e) {
    if (context.mounted) {
      showSnack(context, e.code == 'provider_not_configured' ? l.imouLoginUnavailable : l.genericError, icon: Icons.schedule);
    }
  }
}

/// Po powrocie z logowania Imou (adres z `imou_code`) kończy połączenie.
class ImouReturnHandler extends ConsumerStatefulWidget {
  const ImouReturnHandler({super.key});

  @override
  ConsumerState<ImouReturnHandler> createState() => _ImouReturnHandlerState();
}

class _ImouReturnHandlerState extends ConsumerState<ImouReturnHandler> {
  static String? _handled;

  @override
  void initState() {
    super.initState();
    final code = kIsWeb ? Uri.base.queryParameters['imou_code'] : null;
    if (code == null || code == _handled) return;
    _handled = code;
    WidgetsBinding.instance.addPostFrameCallback((_) => _finish(code));
  }

  Future<void> _finish(String code) async {
    final l = AppLocalizations.of(context);
    final homeId = ref.read(currentHomeProvider)?.id ?? '';
    String message;
    try {
      final r = await ref.read(homeRepositoryProvider).completeImouOAuth(homeId, code);
      final devices = (r['devices'] as num?)?.toInt() ?? 0;
      message = r['listError'] != null
          ? l.imouConnectedNoList('${r['listError']}')
          : l.imouConnectedResult(devices, r['snapshot'] == 'ok' ? l.imouSnapshotOk : l.imouSnapshotFailed('${r['snapshot']}'));
    } on HubException catch (e) {
      message = e.code == 'imou_code_invalid' ? l.imouCodeInvalid : l.genericError;
    } catch (_) {
      message = l.genericError;
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.imouConnectTitle),
        content: Text(message),
        actions: [FilledButton(onPressed: () => Navigator.pop(c), child: Text(l.ok))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Instalator wybiera kamery ze swojego konta Imou dla bieżącego domu.
Future<void> showImouAssignDialog(BuildContext context, String homeId) =>
    showDialog<void>(context: context, builder: (_) => _ImouAssignDialog(homeId: homeId));

class _ImouAssignDialog extends ConsumerStatefulWidget {
  const _ImouAssignDialog({required this.homeId});
  final String homeId;

  @override
  ConsumerState<_ImouAssignDialog> createState() => _ImouAssignDialogState();
}

class _ImouAssignDialogState extends ConsumerState<_ImouAssignDialog> {
  List<InstallerCamera>? _cameras;
  final Set<String> _selected = {};
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final assigned = (ref.read(homeDevicesProvider).value ?? const [])
        .where((d) => d.provider == IntegrationProvider.imou)
        .map((d) => d.externalId);
    _selected.addAll(assigned);
    ref.read(homeRepositoryProvider).imouCameras().then((list) {
      if (mounted) setState(() => _cameras = list);
    }).catchError((Object e) {
      if (mounted) {
        setState(() => _error = e is HubException && e.code == 'provider_not_configured'
            ? AppLocalizations.of(context).imouNotConfigured
            : AppLocalizations.of(context).genericError);
      }
    });
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      final chosen = [for (final c in _cameras ?? const <InstallerCamera>[]) if (_selected.contains(c.externalId)) c];
      final n = await ref.read(homeRepositoryProvider).assignImouCameras(widget.homeId, chosen);
      if (mounted) {
        Navigator.pop(context);
        showSuccess(context, l.camerasAssigned(n), icon: Icons.videocam);
      }
    } catch (_) {
      if (mounted) setState(() => _error = l.genericError);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cameras = _cameras;
    return AlertDialog(
      title: Text(l.assignCamerasTitle),
      content: SizedBox(
        width: 480,
        child: _error != null
            ? Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))
            : cameras == null
                ? const SizedBox(height: 120, child: Center(child: CircularProgressIndicator()))
                : cameras.isEmpty
                    ? Text(l.noInstallerCameras)
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(l.assignCamerasHint),
                          const SizedBox(height: 8),
                          Flexible(
                            child: ListView(
                              shrinkWrap: true,
                              children: [
                                for (final c in cameras)
                                  CheckboxListTile(
                                    value: _selected.contains(c.externalId),
                                    onChanged: (v) => setState(() => v == true ? _selected.add(c.externalId) : _selected.remove(c.externalId)),
                                    secondary: Icon(c.online ? Icons.videocam : Icons.videocam_off_outlined),
                                    title: Text(c.name),
                                    subtitle: Text([?c.model, if (!c.online) l.deviceOffline].join(' · ')),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(onPressed: _saving || cameras == null ? null : _save, child: Text(l.save)),
      ],
    );
  }
}
