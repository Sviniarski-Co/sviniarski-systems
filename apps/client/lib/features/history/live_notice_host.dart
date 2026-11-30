import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/router.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../account/user_avatar.dart';

/// Wydźwięk komunikatu — decyduje o kolorze ikony.
enum NoticeTone { info, success, error }

/// Każdy komunikat w aplikacji: „Anna · teraz — Garaż: Otwórz”,
/// „Zapisano”, „Skopiowano klucz”, „Kod jest nieprawidłowy”…
/// Wszystkie mają ten sam wygląd: mała karta w kolorach motywu.
@immutable
class LiveNotice {
  /// Powiadomienie o domowniku: zdjęcie, nick, „teraz” i co zrobił.
  const LiveNotice({
    required this.id,
    required String this.who,
    required this.what,
    required this.icon,
    this.avatarUrl,
    this.deviceId,
    this.tone = NoticeTone.info,
  })  : actionLabel = null,
        onAction = null,
        visibleFor = null;

  /// Zwykły komunikat aplikacji (bez osoby).
  LiveNotice.message(
    this.what, {
    this.icon = Icons.info_outline,
    this.tone = NoticeTone.info,
    this.actionLabel,
    this.onAction,
    this.visibleFor,
  }) : id = -DateTime.now().microsecondsSinceEpoch,
        who = null,
        avatarUrl = null,
        deviceId = null;

  final int id;

  /// null = komunikat aplikacji, nie powiadomienie o osobie.
  final String? who;
  final String what;
  final IconData icon;
  final String? avatarUrl;
  final String? deviceId;
  final NoticeTone tone;

  /// Przycisk na karcie, np. „Pobierz” przy nowej wersji aplikacji.
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Jak długo karta jest widoczna; null = [LiveNotices.visibleFor].
  final Duration? visibleFor;
}

/// Widoczne komunikaty (najwyżej 3 naraz; każdy znika sam).
class LiveNotices extends Notifier<List<LiveNotice>> {
  static const visibleFor = Duration(seconds: 6);
  static const maxVisible = 3;
  final _timers = <int, Timer>{};

  @override
  List<LiveNotice> build() {
    ref.onDispose(() {
      for (final t in _timers.values) {
        t.cancel();
      }
    });
    return const [];
  }

  void show(LiveNotice n) {
    // Ten sam komunikat dwa razy z rzędu (np. podwójne kliknięcie) — raz.
    final next = [
      for (final x in state)
        if (!(x.who == null && n.who == null && x.what == n.what)) x,
      n,
    ];
    while (next.length > maxVisible) {
      _timers.remove(next.first.id)?.cancel();
      next.removeAt(0);
    }
    for (final x in state) {
      if (!next.contains(x)) _timers.remove(x.id)?.cancel();
    }
    state = next;
    _timers[n.id] = Timer(n.visibleFor ?? visibleFor, () => dismiss(n.id));
  }

  void dismiss(int id) {
    _timers.remove(id)?.cancel();
    state = [for (final n in state) if (n.id != id) n];
  }
}

final liveNoticesProvider = NotifierProvider<LiveNotices, List<LiveNotice>>(LiveNotices.new);

/// Pokazuje komunikat w nowym stylu z dowolnego miejsca aplikacji.
void showNotice(BuildContext context, LiveNotice notice) =>
    ProviderScope.containerOf(context, listen: false).read(liveNoticesProvider.notifier).show(notice);

/// Miejsce na komunikaty: prawy górny róg (na telefonie u góry).
/// Rysowane nad całą aplikacją — także nad oknami dialogowymi.
class LiveNoticeHost extends ConsumerWidget {
  const LiveNoticeHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notices = ref.watch(liveNoticesProvider);
    if (notices.isEmpty) return const SizedBox.shrink();
    final mq = MediaQuery.of(context);
    final compact = mq.size.width < 720;
    return Positioned(
      top: mq.padding.top + 80,
      right: 12,
      left: compact ? 12 : null,
      child: Align(
        alignment: compact ? Alignment.topCenter : Alignment.topRight,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final n in notices.reversed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _NoticeCard(key: ValueKey(n.id), notice: n),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoticeCard extends ConsumerWidget {
  const _NoticeCard({super.key, required this.notice});
  final LiveNotice notice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final hc = Theme.of(context).extension<BrandTokens>()?.isHighContrast ?? false;
    final reduceMotion = ref.watch(settingsProvider.select((s) => s.reduceMotion));
    final n = notice;
    final ctrl = ref.read(liveNoticesProvider.notifier);

    final (accent, onAccent) = switch (n.tone) {
      NoticeTone.error => (scheme.error, scheme.onError),
      NoticeTone.success => (scheme.tertiary, scheme.onTertiary),
      NoticeTone.info => (scheme.primary, scheme.onPrimary),
    };

    final Widget leading = n.who == null
        // Komunikat aplikacji: ikona w kolorowym kółku.
        ? Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: accent.withValues(alpha: 0.16), shape: BoxShape.circle),
            child: Icon(n.icon, size: 20, color: accent),
          )
        // Domownik: zdjęcie z małą ikoną urządzenia w rogu.
        : SizedBox(
            width: 40,
            height: 40,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                UserAvatar(label: n.who!, url: n.avatarUrl, radius: 18),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: scheme.surfaceContainerHigh, width: 2),
                    ),
                    child: Icon(n.icon, size: 11, color: onAccent),
                  ),
                ),
              ],
            ),
          );

    final body = n.who == null
        ? Text(
            n.what,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: text.bodyMedium?.copyWith(color: scheme.onSurface, fontWeight: FontWeight.w500),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      n.who!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: scheme.onSurface),
                    ),
                  ),
                  Text(' · ${l.noticeNow}', style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                n.what,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          );

    final card = Material(
      color: scheme.surfaceContainerHigh,
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: hc ? scheme.primary : (n.tone == NoticeTone.error ? scheme.error.withValues(alpha: 0.6) : scheme.outlineVariant),
          width: hc ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: n.deviceId == null
            ? () => ctrl.dismiss(n.id)
            : () {
                ctrl.dismiss(n.id);
                ref.read(routerProvider).go('/devices/${n.deviceId}');
              },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          child: Row(
            children: [
              leading,
              const SizedBox(width: 12),
              Expanded(child: body),
              if (n.actionLabel != null && n.onAction != null)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: FilledButton.tonal(
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: () {
                      ctrl.dismiss(n.id);
                      n.onAction!();
                    },
                    child: Text(n.actionLabel!),
                  ),
                ),
              // Bez podpowiedzi (Tooltip) — karta leży nad nawigatorem,
              // gdzie nie ma warstwy na dymki. Opis ma czytnik ekranu.
              Semantics(
                button: true,
                label: MaterialLocalizations.of(context).closeButtonLabel,
                excludeSemantics: true,
                child: IconButton(
                  visualDensity: VisualDensity.compact,
                  iconSize: 18,
                  icon: Icon(Icons.close, color: scheme.onSurfaceVariant),
                  onPressed: () => ctrl.dismiss(n.id),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final announced = Semantics(
      liveRegion: true,
      label: n.who == null ? n.what : '${n.who}: ${n.what}',
      child: card,
    );

    if (reduceMotion) return announced;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(24 * (1 - t), 0), child: child),
      ),
      child: announced,
    );
  }
}
