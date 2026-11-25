import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/home_context.dart';
import '../../data/home_repository.dart';
import '../../data/hub_client.dart';
import '../../domain/integration.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shared/labels.dart';

Future<void> showConnectDialog(BuildContext context, IntegrationProvider provider) {
  return showDialog<void>(
    context: context,
    builder: (_) => _ConnectDialog(provider: provider),
  );
}

class _ConnectDialog extends ConsumerStatefulWidget {
  const _ConnectDialog({required this.provider});
  final IntegrationProvider provider;

  @override
  ConsumerState<_ConnectDialog> createState() => _ConnectDialogState();
}

class _ConnectDialogState extends ConsumerState<_ConnectDialog> {
  final _token = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  bool? _oauthAvailable;
  String? _error;

  @override
  void initState() {
    super.initState();
    _checkOAuth();
  }

  @override
  void dispose() {
    _token.dispose();
    super.dispose();
  }

  bool get _tokenMode => widget.provider == IntegrationProvider.supla;

  String get _homeId => ref.read(currentHomeProvider)?.id ?? '';

  /// Adres powrotu po OAuth: na webie bieżąca strona, w aplikacjach własny schemat.
  String get _redirect => kIsWeb
      ? Uri.base.replace(fragment: '/advanced/integrations', queryParameters: {}).toString()
      : 'sviniarski://integrations';

  Future<void> _checkOAuth() async {
    try {
      final url = await ref
          .read(homeRepositoryProvider)
          .oauthUrl(widget.provider, homeId: _homeId, redirect: _redirect);
      if (mounted) setState(() => _oauthAvailable = url != null);
    } catch (_) {
      if (mounted) setState(() => _oauthAvailable = false);
    }
  }

  Future<void> _oauth() async {
    final url = await ref
        .read(homeRepositoryProvider)
        .oauthUrl(widget.provider, homeId: _homeId, redirect: _redirect);
    if (url != null) {
      await launchUrl(url, webOnlyWindowName: '_self');
    }
  }

  String _reason(AppLocalizations l, Object e) => switch (e) {
        HubException(code: 'supla_rejected_token' || 'invalid_token') => l.errTokenRejected,
        HubException(code: 'hub_unreachable') => l.errHubUnreachable,
        _ => '$e',
      };

  Future<void> _connectToken() async {
    final l = AppLocalizations.of(context);
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(homeRepositoryProvider).connectSuplaToken(_homeId, _token.text);
      if (!mounted) return;
      showSuccess(context, l.connectedSnack(widget.provider.displayName), icon: Icons.link);
      Navigator.of(context).pop();
    } catch (e) {
      setState(() => _error = l.connectFailed(_reason(l, e)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final name = widget.provider.displayName;

    return AlertDialog(
      title: Text(l.connectTitle(name)),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. OAuth
                Text(l.connectOAuthHint, style: text.bodyMedium),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _oauthAvailable == true && !_busy ? _oauth : null,
                  icon: _oauthAvailable == null
                      ? const SizedBox(
                          width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.login),
                  label: Text(l.connectOAuth(name)),
                ),
                if (_oauthAvailable == false) ...[
                  const SizedBox(height: 8),
                  Text(_tokenMode ? l.oauthUnavailable(name) : l.oauthSoon(name),
                      style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                ],
                // Token osobisty — tylko Supla (eWeLink łączy się wyłącznie przez logowanie).
                if (_tokenMode) ...[
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(l.orUseToken, style: text.bodySmall),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // 2. Token osobisty
                  TextFormField(
                    controller: _token,
                    enabled: !_busy,
                    minLines: 1,
                    maxLines: 3,
                    autofocus: false,
                    decoration: InputDecoration(
                      labelText: l.tokenLabel,
                      prefixIcon: const Icon(Icons.key),
                    ),
                    validator: (v) {
                      final t = v?.trim() ?? '';
                      return t.contains('.') && t.length >= 20 ? null : l.tokenInvalid;
                    },
                    onFieldSubmitted: (_) => _connectToken(),
                  ),
                  const SizedBox(height: 8),
                  Text(l.suplaTokenHelp,
                      style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Text(_error!, style: TextStyle(color: scheme.error)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        if (_tokenMode)
          FilledButton(
            onPressed: _busy ? null : _connectToken,
            child: _busy
                ? const SizedBox(
                    width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(l.connect),
          ),
      ],
    );
  }
}
