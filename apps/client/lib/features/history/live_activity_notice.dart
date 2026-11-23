import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_repository.dart';
import '../../data/account_repository.dart';
import '../../data/home_context.dart';
import '../../domain/activity.dart';
import '../../domain/device.dart';
import '../../domain/home.dart';
import '../../l10n/gen/app_localizations.dart';
import 'activity_text.dart';
import 'live_notice_host.dart';

/// Powiadomienie jest „na żywo”: tylko zdarzenie sprzed najwyżej 2 minut
/// (zapas na opóźnienie sieci i różnicę zegarów). Starsze są tylko w Historii.
const noticeWindow = Duration(minutes: 2);

/// Rodzaje zdarzeń, o których domownicy dostają powiadomienie na żywo.
/// Nowy rodzaj powiadomienia = dopisać go tutaj i opisać w [noticeFor].
const noticeKinds = {'command', 'scene_run', 'member_joined'};

/// Nowe zdarzenia innych domowników, których jeszcze nie pokazaliśmy.
///
/// [before] i [after] to historia przed i po zmianie (najnowsze pierwsze).
/// Niczego nie pokazujemy przy pierwszym wczytaniu ani po przełączeniu
/// domu (dołączenie do domu nie może zalać starymi wpisami) — tylko to,
/// co dzieje się, gdy aplikacja jest otwarta. Własne zdarzenia i odczyty
/// czujników pomijamy, a serię (np. ruchy suwakiem) pokazujemy raz.
List<ActivityEvent> othersNewEvents(
  HomeActivity? before,
  HomeActivity after,
  String? me, {
  DateTime? now,
}) {
  if (before == null || before.homeId != after.homeId) return const [];
  final known = before.events.fold<int>(0, (m, e) => e.id > m ? e.id : m);
  final since = (now ?? DateTime.now()).subtract(noticeWindow);
  final fresh = [
    for (final e in after.events)
      if (e.id > known &&
          e.createdAt.isAfter(since) &&
          noticeKinds.contains(e.kind) &&
          e.actorId != null &&
          e.actorId != me)
        e,
  ];
  return collapseBursts(fresh).reversed.toList();
}

/// Treść karty dla zdarzenia innego domownika. Jedyne miejsce, które
/// decyduje, jak wygląda dane powiadomienie.
LiveNotice noticeFor(
  AppLocalizations l,
  ActivityEvent e,
  Map<String, Device> devices,
  Map<String, Member> members,
) {
  final member = members[e.actorId];
  switch (e.kind) {
    case 'member_joined':
      return LiveNotice(
        id: e.id,
        who: member?.label ?? e.str('name') ?? l.historySomeone,
        what: l.noticeMemberJoined,
        icon: Icons.group_add,
        avatarUrl: member?.avatarUrl,
      );
    default:
      return LiveNotice(
        id: e.id,
        who: member?.label ?? l.historySomeone,
        what: describeActivity(l, e, devices),
        icon: activityIcon(e, devices),
        avatarUrl: member?.avatarUrl,
        deviceId: e.deviceId != null && devices.containsKey(e.deviceId) ? e.deviceId : null,
      );
  }
}

/// Wywoływane w budowaniu powłoki aplikacji: gdy inny domownik czegoś użyje
/// albo dołączy do domu, pokazuje małą kartę w rogu ekranu.
void listenForOthersActivity(WidgetRef ref, BuildContext context) {
  // Domownicy i urządzenia muszą być wczytane zawsze, a nie dopiero po
  // wejściu w Ustawienia/Historię — inaczej powiadomienie nie zna nicku
  // („Ktoś”) ani nazwy urządzenia. Nasłuch bez przebudowy ekranu.
  ref.listen(membersProvider, (_, _) {});
  ref.listen(homeDevicesProvider, (_, _) {});

  ref.listen<AsyncValue<HomeActivity>>(activityProvider, (prev, next) {
    final after = next.value;
    if (after == null) return;
    final me = ref.read(authRepositoryProvider).currentUser?.id;
    final fresh = othersNewEvents(prev?.value, after, me);
    if (fresh.isEmpty) return;

    final l = AppLocalizations.of(context);
    final devices = {for (final d in ref.read(homeDevicesProvider).value ?? const <Device>[]) d.id: d};
    final members = {for (final m in ref.read(membersProvider).value ?? const <Member>[]) m.userId: m};
    final notices = ref.read(liveNoticesProvider.notifier);
    for (final e in fresh) {
      notices.show(noticeFor(l, e, devices, members));
    }
  });
}

/// Karta dla osoby, która właśnie dołączyła do domu: „Dołączyłeś(-aś)
/// do domu »…«”. Nazwa domu dociera chwilę po przyjęciu zaproszenia.
Future<void> showJoinedHomeNotice(WidgetRef ref, AppLocalizations l, String homeId) async {
  String? name;
  for (var i = 0; i < 15 && name == null; i++) {
    name = ref.read(homesProvider).value?.where((h) => h.id == homeId).firstOrNull?.name;
    if (name == null) await Future<void>.delayed(const Duration(milliseconds: 200));
  }
  final me = ref.read(profileProvider).value;
  ref.read(liveNoticesProvider.notifier).show(LiveNotice(
        // Ujemne id — nie koliduje z numerami wpisów historii.
        id: -DateTime.now().millisecondsSinceEpoch,
        who: me?.label ?? '',
        what: l.noticeYouJoined(name ?? ''),
        icon: Icons.home,
        avatarUrl: me?.avatarUrl,
      ));
}
