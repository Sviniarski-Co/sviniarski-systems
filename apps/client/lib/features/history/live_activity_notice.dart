import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_repository.dart';
import '../../data/account_repository.dart';
import '../../data/home_context.dart';
import '../../data/remote_motion.dart';
import '../../domain/activity.dart';
import '../../domain/device.dart';
import '../../domain/home.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shared/labels.dart';
import 'activity_text.dart';
import 'live_notice_host.dart';

/// Powiadomienie jest „na żywo”: tylko zdarzenie sprzed najwyżej 2 minut
/// (zapas na opóźnienie sieci i różnicę zegarów). Starsze są tylko w Historii.
const noticeWindow = Duration(minutes: 2);

/// Akcje na urządzeniach: powiadomienie dostają wszyscy domownicy OPRÓCZ
/// osoby, która je wykonała (ona widzi efekt od razu na kafelku).
const deviceNoticeKinds = {'command', 'scene_run'};

/// Zmiany dotyczące domu i domowników: powiadomienie dostaje KAŻDA strona,
/// także autor zmiany (z tekstem „zmieniłeś(-aś)…”).
const householdNoticeKinds = {
  'member_joined',
  'member_removed',
  'member_role_changed',
  'home_renamed',
};

/// Wszystkie rodzaje zdarzeń z powiadomieniem na żywo.
/// Nowy rodzaj = dopisać go do jednej z list powyżej i opisać w [noticeFor].
const noticeKinds = {...deviceNoticeKinds, ...householdNoticeKinds};

/// Czy [me] ma dostać powiadomienie o zdarzeniu [e]. [client] — to okno
/// aplikacji (domyślnie [appClientId]).
bool noticeIsFor(ActivityEvent e, String? me, {String? client}) {
  if (!noticeKinds.contains(e.kind) || e.actorId == null) return false;
  if (e.actorId != me) return true;
  // Własne zdarzenie: akcje na urządzeniach — tylko gdy wysłała je inna
  // aplikacja tego konta (np. telefon, gdy otwarty jest komputer); ta, która
  // je wysłała, widzi efekt od razu na kafelku. Dołączenie i opuszczenie
  // domu autor widzi od razu w aplikacji (osobna karta), więc też nie.
  if (deviceNoticeKinds.contains(e.kind)) return e.str('client') != null && !sentHere(e, client: client);
  if (e.kind == 'member_joined' || e.isSelfLeave) return false;
  return true;
}

/// Nowe zdarzenia, których jeszcze nie pokazaliśmy (zasady: [noticeIsFor]).
///
/// [before] i [after] to historia przed i po zmianie (najnowsze pierwsze).
/// Niczego nie pokazujemy przy pierwszym wczytaniu ani po przełączeniu
/// domu (dołączenie do domu nie może zalać starymi wpisami) — tylko to,
/// co dzieje się, gdy aplikacja jest otwarta. Odczyty czujników pomijamy,
/// a serię (np. ruchy suwakiem) pokazujemy raz.
List<ActivityEvent> newNoticeEvents(
  HomeActivity? before,
  HomeActivity after,
  String? me, {
  DateTime? now,
  String? client,
}) {
  if (before == null || before.homeId != after.homeId) return const [];
  final known = before.events.fold<int>(0, (m, e) => e.id > m ? e.id : m);
  final since = (now ?? DateTime.now()).subtract(noticeWindow);
  final fresh = [
    for (final e in after.events)
      if (e.id > known &&
          e.createdAt.isAfter(since) &&
          noticeIsFor(e, me, client: client))
        e,
  ];
  return collapseBursts(fresh).reversed.toList();
}

/// Treść karty dla zdarzenia. Jedyne miejsce, które decyduje, jak wygląda
/// dane powiadomienie — autor zmiany dostaje tekst w drugiej osobie.
LiveNotice noticeFor(
  AppLocalizations l,
  ActivityEvent e,
  Map<String, Device> devices,
  Map<String, Member> members, {
  String? me,
}) {
  final member = members[e.actorId];
  final who = member?.label ?? l.historySomeone;
  final name = e.str('name') ?? l.historySomeone;
  final mine = e.actorId != null && e.actorId == me;
  switch (e.kind) {
    case 'member_joined':
      return LiveNotice(
        id: e.id,
        who: member?.label ?? name,
        what: l.noticeMemberJoined,
        icon: Icons.group_add,
        avatarUrl: member?.avatarUrl,
      );
    case 'member_removed':
      // Sam opuścił dom — albo usunął go administrator.
      return LiveNotice(
        id: e.id,
        who: e.isSelfLeave ? name : who,
        what: e.isSelfLeave
            ? l.noticeMemberLeft
            : mine
                ? l.noticeYouRemoved(name)
                : l.noticeMemberRemoved(name),
        icon: e.isSelfLeave ? Icons.logout : Icons.person_remove,
        avatarUrl: member?.avatarUrl,
      );
    case 'member_role_changed':
      final role = HomeRole.values.where((r) => r.name == e.str('to')).firstOrNull;
      final roleText = role == null ? (e.str('to') ?? '') : roleLabel(l, role);
      return LiveNotice(
        id: e.id,
        who: who,
        // Osoba, której rolę zmieniono, dostaje to po swojemu.
        what: e.str('user') == me
            ? l.noticeYourRole(roleText)
            : mine
                ? l.noticeYouChangedRole(name, roleText)
                : l.noticeRoleChanged(name, roleText),
        icon: Icons.admin_panel_settings,
        avatarUrl: member?.avatarUrl,
      );
    case 'home_renamed':
      final to = e.str('to') ?? '';
      return LiveNotice(
        id: e.id,
        who: who,
        what: mine ? l.noticeYouRenamedHome(to) : l.noticeHomeRenamed(to),
        icon: Icons.home_outlined,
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

/// Wywoływane w budowaniu powłoki aplikacji: nowe zdarzenia w domu
/// (zasady: [noticeIsFor]) pokazuje jako małe karty w rogu ekranu.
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
    final fresh = newNoticeEvents(prev?.value, after, me);
    if (fresh.isEmpty) return;

    final l = AppLocalizations.of(context);
    unawaited(_showInOrder(ref, l, fresh, me));
  });

  // Dom zniknął z listy, choć nikt go nie opuszczał z tego urządzenia —
  // administrator usunął nas z domu.
  ref.listen<AsyncValue<List<Home>>>(homesProvider, (prev, next) {
    final before = prev?.value;
    final after = next.value;
    if (before == null || after == null) return;
    if (ref.read(authRepositoryProvider).currentUser == null) return; // wylogowanie
    final still = {for (final h in after) h.id};
    final l = AppLocalizations.of(context);
    for (final h in before) {
      if (still.contains(h.id)) continue;
      if (_leavingHomes.remove(h.id)) continue; // sami opuściliśmy
      ref.read(liveNoticesProvider.notifier).show(LiveNotice(
            id: -DateTime.now().microsecondsSinceEpoch,
            who: h.name,
            what: l.noticeYouWereRemoved(h.name),
            icon: Icons.person_remove,
          ));
    }
  });
}

Future<void> _showInOrder(WidgetRef ref, AppLocalizations l, List<ActivityEvent> fresh, String? me) async {
  for (final e in fresh) {
    // Nowy domownik: chwila na wczytanie jego profilu, żeby karta od razu
    // miała zdjęcie i nick (lista domowników odświeża się tuż po wpisie).
    if (e.kind == 'member_joined') {
      for (var i = 0; i < 20 && _member(ref, e.actorId)?.avatarUrl == null; i++) {
        if (_member(ref, e.actorId) != null && i >= 5) break; // profil bez zdjęcia
        await Future<void>.delayed(const Duration(milliseconds: 150));
      }
    }
    final devices = {for (final d in ref.read(homeDevicesProvider).value ?? const <Device>[]) d.id: d};
    final members = {for (final m in ref.read(membersProvider).value ?? const <Member>[]) m.userId: m};
    ref.read(liveNoticesProvider.notifier).show(noticeFor(l, e, devices, members, me: me));
  }
}

Member? _member(WidgetRef ref, String? userId) =>
    ref.read(membersProvider).value?.where((m) => m.userId == userId).firstOrNull;

/// Domy, które użytkownik właśnie opuszcza z tego urządzenia.
final _leavingHomes = <String>{};

/// Wywołać tuż przed opuszczeniem domu — wtedy jego zniknięcie z listy
/// nie zostanie uznane za usunięcie przez administratora.
void markLeavingHome(String homeId) => _leavingHomes.add(homeId);

/// Karta dla osoby, która opuściła dom.
void showLeftHomeNotice(WidgetRef ref, AppLocalizations l, String homeName) {
  final me = ref.read(profileProvider).value;
  ref.read(liveNoticesProvider.notifier).show(LiveNotice(
        id: -DateTime.now().microsecondsSinceEpoch,
        who: me?.label ?? '',
        what: l.noticeYouLeft(homeName),
        icon: Icons.logout,
        avatarUrl: me?.avatarUrl,
      ));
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
