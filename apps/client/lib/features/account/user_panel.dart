import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_repository.dart';
import '../../core/router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/account_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import 'user_avatar.dart';

/// Panel użytkownika: zdjęcie, nick i zębatka ustawień profilu.
///
/// * [Axis.vertical] — na dole bocznego menu: duże zdjęcie, pod nim nick,
///   pod nim zębatka.
/// * [Axis.horizontal] — gdy bocznego menu nie ma (telefon): w górnym pasku
///   obok ustawień dostępności, wszystko w jednym rzędzie.
///
/// Kliknięcie w dowolne miejsce panelu otwiera ustawienia konta.
class UserPanel extends ConsumerWidget {
  const UserPanel({super.key, this.axis = Axis.vertical, this.large = true});

  final Axis axis;

  /// Tylko w układzie pionowym: większe zdjęcie przy rozwiniętym menu.
  final bool large;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    // Dopóki profil z bazy się nie wczyta, panel pokazuje dane z logowania
    // (nazwa z e-maila, inicjał) — nigdy nie znika.
    final user = ref.watch(authRepositoryProvider).currentUser;
    final profile = ref.watch(profileProvider).value ??
        (user == null
            ? null
            : UserProfile(id: user.id, email: user.email, displayName: user.displayName));
    if (profile == null) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final hc = Theme.of(context).extension<BrandTokens>()!.isHighContrast;
    void open() => context.go(AppDestination.settings.path);

    final gear = Icon(Icons.settings_outlined,
        size: axis == Axis.vertical ? 22 : 20, color: scheme.onSurfaceVariant);

    final Widget content;
    if (axis == Axis.vertical) {
      content = Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 8, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            UserAvatar(
              label: profile.label,
              url: profile.avatarUrl,
              radius: large ? 40 : 28,
            ),
            const SizedBox(height: 10),
            Text(
              profile.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: (large ? text.titleMedium : text.labelLarge)
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            gear,
          ],
        ),
      );
    } else {
      content = Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            UserAvatar(label: profile.label, url: profile.avatarUrl, radius: 18),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 110),
              child: Text(
                profile.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 6),
            gear,
          ],
        ),
      );
    }

    return Tooltip(
      message: l.openSettings,
      child: Semantics(
        button: true,
        label: '${profile.label}, ${l.openSettings}',
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(axis == Axis.vertical ? 18 : 999),
            side: hc
                ? BorderSide(color: scheme.primary, width: 2)
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: open, child: content),
        ),
      ),
    );
  }
}
