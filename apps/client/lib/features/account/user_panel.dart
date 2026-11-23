import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/account_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import 'user_avatar.dart';

/// Panel użytkownika na dole bocznego menu: zdjęcie, nick, e-mail,
/// a kliknięcie otwiera ustawienia konta.
class UserPanel extends ConsumerWidget {
  const UserPanel({super.key, required this.extended});
  final bool extended;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final profile = ref.watch(profileProvider).value;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final hc = Theme.of(context).extension<BrandTokens>()!.isHighContrast;
    if (profile == null) return const SizedBox(height: 16);

    void open() => context.go(AppDestination.settings.path);

    if (!extended) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
        child: Tooltip(
          message: '${profile.label} – ${l.openSettings}',
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: open,
            child: UserAvatar(label: profile.label, url: profile.avatarUrl, radius: 22),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      child: SizedBox(
        width: 186,
        child: Material(
          color: scheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: hc ? scheme.primary : scheme.outlineVariant, width: hc ? 2 : 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: open,
            child: Semantics(
              button: true,
              label: '${profile.label}, ${l.openSettings}',
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    UserAvatar(label: profile.label, url: profile.avatarUrl, radius: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(profile.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                          Text(profile.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                        ],
                      ),
                    ),
                    Icon(Icons.settings_outlined, size: 20, color: scheme.onSurfaceVariant),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
