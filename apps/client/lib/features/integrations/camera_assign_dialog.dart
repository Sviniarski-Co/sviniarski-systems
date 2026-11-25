import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
