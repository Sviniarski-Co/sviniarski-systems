import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_repository.dart';
import '../../data/home_context.dart';
import '../../data/home_repository.dart';
import '../../domain/home.dart';
import '../../l10n/gen/app_localizations.dart';
import '../account/user_avatar.dart';
import '../shared/labels.dart';
import '../history/live_activity_notice.dart';

/// Dom i domownicy: nazwa domu, lista członków z rolami, zaproszenia,
/// dołączanie do cudzego domu i przełączanie między domami.
class MembersSection extends ConsumerWidget {
  const MembersSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final home = ref.watch(currentHomeProvider);
    final homes = ref.watch(homesProvider).value ?? const <Home>[];
    final members = ref.watch(membersProvider).value ?? const <Member>[];
    final me = ref.watch(authRepositoryProvider).currentUser?.id;
    final repo = ref.read(homeRepositoryProvider);
    if (home == null) return const LinearProgressIndicator();
    final canManage = home.role.canManage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Bieżący dom
        Row(
          children: [
            Icon(Icons.home_outlined, color: scheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(home.name, style: text.titleMedium),
                  Text(roleLabel(l, home.role), style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
            if (canManage)
              IconButton(
                tooltip: l.rename,
                icon: const Icon(Icons.edit_outlined),
                onPressed: () async {
                  final name = await textDialog(context, title: l.rename, label: l.homeName, initial: home.name);
                  if (name != null && context.mounted) {
                    await guarded(context, () => repo.renameHome(home.id, name));
                  }
                },
              ),
          ],
        ),
        if (homes.length > 1) ...[
          const SizedBox(height: 12),
          Text(l.homesLabel, style: text.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final h in homes)
                ChoiceChip(
                  label: Text(h.name),
                  selected: h.id == home.id,
                  onSelected: (_) => ref.read(selectedHomeIdProvider.notifier).select(h.id),
                ),
            ],
          ),
        ],
        const SizedBox(height: 20),
        Text(l.membersTitle, style: text.titleSmall),
        const SizedBox(height: 4),
        for (final m in members)
          _MemberTile(
            member: m,
            isMe: m.userId == me,
            controls: canManage && m.role != HomeRole.owner && m.userId != me
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButton<HomeRole>(
                        value: m.role,
                        underline: const SizedBox.shrink(),
                        onChanged: (r) {
                          if (r != null) guarded(context, () => repo.setMemberRole(home.id, m.userId, r));
                        },
                        items: [
                          for (final r in HomeRole.values.where((r) => r != HomeRole.owner))
                            DropdownMenuItem(value: r, child: Text(roleLabel(l, r))),
                        ],
                      ),
                      IconButton(
                        tooltip: l.removeMember,
                        icon: Icon(Icons.person_remove_outlined, color: scheme.error),
                        onPressed: () async {
                          if (await confirmDialog(context, l.removeMemberConfirm(m.label)) && context.mounted) {
                            await guarded(context, () => repo.removeMember(home.id, m.userId));
                          }
                        },
                      ),
                    ],
                  )
                : Text(roleLabel(l, m.role), style: text.bodyMedium),
          ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            if (canManage)
              FilledButton.icon(
                onPressed: () => _invite(context, ref, home),
                icon: const Icon(Icons.person_add_alt),
                label: Text(l.inviteMember),
              ),
            OutlinedButton.icon(
              onPressed: () => _join(context, ref),
              icon: const Icon(Icons.vpn_key_outlined),
              label: Text(l.joinHome),
            ),
            if (home.role != HomeRole.owner && me != null)
              TextButton.icon(
                onPressed: () async {
                  if (await confirmDialog(context, l.leaveHomeConfirm(home.name), confirm: l.leaveHome) &&
                      context.mounted) {
                    await guarded(context, () async {
                      // Najpierw znacznik — zniknięcie domu z listy to wtedy
                      // „opuściłeś”, a nie „usunięto Cię”.
                      markLeavingHome(home.id);
                      await repo.removeMember(home.id, me);
                      showLeftHomeNotice(ref, l, home.name);
                    });
                  }
                },
                icon: Icon(Icons.logout, color: scheme.error),
                label: Text(l.leaveHome, style: TextStyle(color: scheme.error)),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _invite(BuildContext context, WidgetRef ref, Home home) async {
    final l = AppLocalizations.of(context);
    final role = await showDialog<HomeRole>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text(l.inviteRole),
        children: [
          for (final r in [HomeRole.member, HomeRole.admin, HomeRole.child, HomeRole.guest])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c, r),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(roleLabel(l, r), style: const TextStyle(fontSize: 16)),
              ),
            ),
        ],
      ),
    );
    if (role == null || !context.mounted) return;
    String code;
    try {
      code = await ref.read(homeRepositoryProvider).createInvite(home.id, role);
    } catch (_) {
      if (context.mounted) showError(context, l.genericError);
      return;
    }
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.inviteCodeTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SelectableText(
              code,
              style: Theme.of(c).textTheme.headlineMedium?.copyWith(
                    letterSpacing: 4,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 12),
            Text(l.inviteCodeBody, textAlign: TextAlign.center),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: code));
              showSuccess(context, l.copied, icon: Icons.copy);
            },
            icon: const Icon(Icons.copy),
            label: Text(l.copy),
          ),
          FilledButton(onPressed: () => Navigator.pop(c), child: const Text('OK')),
        ],
      ),
    );
  }

  Future<void> _join(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final code = await textDialog(context, title: l.joinHome, label: l.inviteCodeLabel);
    if (code == null || !context.mounted) return;
    try {
      final homeId = await ref.read(homeRepositoryProvider).acceptInvite(code);
      ref.read(selectedHomeIdProvider.notifier).select(homeId);
      // Taka sama karta jak inne powiadomienia: „Dołączyłeś(-aś) do domu …”.
      await showJoinedHomeNotice(ref, l, homeId);
    } on InviteException {
      if (context.mounted) showError(context, l.inviteInvalid);
    } catch (_) {
      if (context.mounted) showError(context, l.genericError);
    }
  }
}

/// Wiersz domownika. Na wąskim ekranie (telefon) rola i przyciski schodzą
/// pod imię i e-mail — inaczej zabierają szerokość i długi adres łamie się
/// po jednej literze.
class _MemberTile extends StatelessWidget {
  const _MemberTile({required this.member, required this.isMe, required this.controls});

  final Member member;
  final bool isMe;
  final Widget controls;

  static const _narrow = 480.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final email = member.email ?? '';

    return LayoutBuilder(
      builder: (context, box) {
        final narrow = box.maxWidth < _narrow;
        final info = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isMe ? '${member.label} ${l.you}' : member.label,
              style: text.titleMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (email.isNotEmpty)
              Tooltip(
                message: email,
                child: Text(
                  email,
                  style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (narrow) Align(alignment: AlignmentDirectional.centerStart, child: controls),
          ],
        );
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            crossAxisAlignment: narrow ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            children: [
              UserAvatar(label: member.label, url: member.avatarUrl),
              const SizedBox(width: 16),
              Expanded(child: info),
              if (!narrow) ...[const SizedBox(width: 12), controls],
            ],
          ),
        );
      },
    );
  }
}
