import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_repository.dart';
import '../../data/home_context.dart';
import '../../domain/activity.dart';
import '../../domain/device.dart';
import '../../domain/home.dart';
import '../../l10n/gen/app_localizations.dart';
import '../account/user_avatar.dart';
import 'activity_text.dart';

/// Nowe akcje innych domowników, których jeszcze nie pokazaliśmy.
///
/// [before] i [after] to historia przed i po zmianie (najnowsze pierwsze).
/// Pierwsze wczytanie historii niczego nie pokazuje — tylko to, co dzieje
/// się, gdy aplikacja jest otwarta. Własne akcje i odczyty czujników pomijamy.
List<ActivityEvent> othersNewActions(
  List<ActivityEvent>? before,
  List<ActivityEvent> after,
  String? me,
) {
  if (before == null) return const [];
  final known = before.fold<int>(0, (m, e) => e.id > m ? e.id : m);
  return [
    for (final e in after.reversed)
      if (e.id > known &&
          e.category == ActivityCategory.action &&
          e.actorId != null &&
          e.actorId != me)
        e,
  ];
}

/// Wywoływane w budowaniu powłoki aplikacji: gdy inny domownik czegoś użyje,
/// pokazuje powiadomienie „Anna — Brama wjazdowa: Otwórz”.
void listenForOthersActivity(WidgetRef ref, BuildContext context) {
  ref.listen<AsyncValue<List<ActivityEvent>>>(activityProvider, (prev, next) {
    final after = next.value;
    if (after == null) return;
    final me = ref.read(authRepositoryProvider).currentUser?.id;
    final fresh = othersNewActions(prev?.value, after, me);
    if (fresh.isEmpty) return;

    final l = AppLocalizations.of(context);
    final devices = {for (final d in ref.read(homeDevicesProvider).value ?? const <Device>[]) d.id: d};
    final members = {for (final m in ref.read(membersProvider).value ?? const <Member>[]) m.userId: m};
    final messenger = ScaffoldMessenger.of(context);

    for (final e in fresh) {
      final member = members[e.actorId];
      final who = member?.label ?? l.historySomeone;
      final what = describeActivity(l, e, devices);
      final deviceId = e.deviceId;
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          content: Row(
            children: [
              UserAvatar(label: who, url: member?.avatarUrl, radius: 16),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(who, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(what),
                  ],
                ),
              ),
            ],
          ),
          action: deviceId != null && devices.containsKey(deviceId)
              ? SnackBarAction(
                  label: l.historyOpenDevice,
                  onPressed: () => GoRouter.of(context).go('/devices/$deviceId'),
                )
              : null,
        ),
      );
    }
  });
}
