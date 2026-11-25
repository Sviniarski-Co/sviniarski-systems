import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/home_context.dart';
import '../../data/home_repository.dart';
import '../../domain/integration.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shell/page_scaffold.dart';
import '../shell/section_tabs.dart';
import '../shared/labels.dart';
import 'camera_assign_dialog.dart';
import 'connect_dialog.dart';
import 'provider_logo.dart';

class IntegrationsPage extends StatelessWidget {
  const IntegrationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PageScaffold(
      tabs: const SectionTabs.advanced(),
      title: l.integrationsTitle,
      subtitle: l.integrationsSubtitle,
      children: const [ImouReturnHandler(), IntegrationGrid()],
    );
  }
}

class IntegrationGrid extends ConsumerWidget {
  const IntegrationGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final infos = ref.watch(integrationsProvider);
    final devices = ref.watch(homeDevicesProvider).value ?? const [];

    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth >= 720 ? 2 : 1;
        const gap = 16.0;
        final w = (c.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final p in IntegrationProvider.values)
              SizedBox(
                width: w,
                child: IntegrationCard(
                  info: infos[p] ?? IntegrationInfo(provider: p),
                  deviceCount: devices.where((d) => d.provider == p).length,
                ),
              ),
          ],
        );
      },
    );
  }
}

class IntegrationCard extends ConsumerWidget {
  const IntegrationCard({super.key, required this.info, required this.deviceCount});

  final IntegrationInfo info;
  final int deviceCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final hc = Theme.of(context).extension<BrandTokens>()!.isHighContrast;
    final provider = info.provider;
    final canManage = ref.watch(currentRoleProvider)?.canManage ?? false;
    final isInstaller = ref.watch(platformAdminProvider).value ?? false;
    final color = hc ? scheme.primary : provider.color;

    final (statusLabel, statusColor) = switch (info.status) {
      IntegrationStatus.connected => (l.statusConnected, hc ? scheme.primary : const Color(0xFF1F9A55)),
      IntegrationStatus.error => (l.statusError, scheme.error),
      _ => (provider.available ? l.statusNotConnected : l.statusComingSoon, scheme.onSurfaceVariant),
    };

    Future<void> disconnect() async {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          content: Text(l.disconnectConfirm(provider.displayName)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.disconnect)),
          ],
        ),
      );
      if (ok == true && context.mounted) {
        await guarded(context, () => ref.read(homeRepositoryProvider).disconnect(info.homeId, provider));
      }
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: hc ? Border.all(color: color, width: 2) : null,
                  ),
                  child: ProviderLogo(provider: provider, size: 52),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(provider.displayName, style: text.titleLarge),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(Icons.circle, size: 10, color: statusColor),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              info.isConnected
                                  ? '$statusLabel · ${l.devicesCount(deviceCount)}'
                                  : statusLabel,
                              style: text.bodySmall?.copyWith(color: statusColor),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(provider.description(l),
                style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
            if (info.accountLabel != null) ...[
              const SizedBox(height: 6),
              Text(l.accountLabel(info.accountLabel!), style: text.bodySmall),
            ],
            if (info.status == IntegrationStatus.error && info.lastError != null) ...[
              const SizedBox(height: 6),
              Text(info.lastError!, style: text.bodySmall?.copyWith(color: scheme.error)),
            ],
            const SizedBox(height: 18),
            // Imou: klient łączy swoje konto Imou; instalator może też przypisać kamery ze swojego konta.
            if (provider == IntegrationProvider.imou)
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (isInstaller && canManage)
                    OutlinedButton.icon(
                      onPressed: () => showImouAssignDialog(context, info.homeId.isEmpty ? (ref.read(currentHomeProvider)?.id ?? '') : info.homeId),
                      icon: const Icon(Icons.videocam),
                      label: Text(info.isConnected ? l.changeCameras : l.assignCameras),
                    ),
                  if (info.isConnected)
                    OutlinedButton.icon(
                      onPressed: canManage ? disconnect : null,
                      icon: const Icon(Icons.link_off),
                      label: Text(l.disconnect),
                    )
                  else
                    FilledButton.icon(
                      onPressed: !canManage ? null : () => connectImou(context, ref),
                      icon: const Icon(Icons.link),
                      label: Text(l.connectImouAccount),
                    ),
                ],
              )
            else
            Align(
              alignment: Alignment.centerRight,
              child: info.isConnected
                  ? OutlinedButton.icon(
                      onPressed: canManage ? disconnect : null,
                      icon: const Icon(Icons.link_off),
                      label: Text(l.disconnect),
                    )
                  : FilledButton.icon(
                      onPressed: !canManage
                          ? null
                          : provider == IntegrationProvider.demo
                          ? () => guarded(context, () async {
                                await ref.read(homeRepositoryProvider).connectDemo(info.homeId);
                                if (context.mounted) showSuccess(context, l.connectedSnack(provider.displayName), icon: Icons.link);
                              })
                          : provider.available
                          ? () => showConnectDialog(context, provider)
                          : () => showSnack(context, l.connectComingSoon, icon: Icons.schedule),
                      icon: const Icon(Icons.link),
                      label: Text(l.connect),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
