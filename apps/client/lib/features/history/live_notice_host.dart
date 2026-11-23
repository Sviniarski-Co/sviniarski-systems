import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../account/user_avatar.dart';

/// Jedno powiadomienie „na żywo”: kto i co zrobił.
@immutable
class LiveNotice {
  const LiveNotice({
    required this.id,
    required this.who,
    required this.what,
    required this.icon,
    this.avatarUrl,
    this.deviceId,
  });

  final int id;
  final String who;
  final String what;
  final IconData icon;
  final String? avatarUrl;
  final String? deviceId;
}

/// Widoczne powiadomienia (najwyżej 3 naraz; każde znika samo).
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
    final next = [...state, n];
    // Za dużo naraz — najstarsze ustępują nowym.
    while (next.length > maxVisible) {
      _timers.remove(next.first.id)?.cancel();
      next.removeAt(0);
    }
    state = next;
    _timers[n.id] = Timer(visibleFor, () => dismiss(n.id));
  }

  void dismiss(int id) {
    _timers.remove(id)?.cancel();
    state = [for (final n in state) if (n.id != id) n];
  }
}

final liveNoticesProvider = NotifierProvider<LiveNotices, List<LiveNotice>>(LiveNotices.new);

/// Miejsce na powiadomienia: prawy górny róg pod paskiem (na telefonie
/// u góry, z marginesami). Małe karty w kolorach bieżącego motywu.
class LiveNoticeHost extends ConsumerWidget {
  const LiveNoticeHost({super.key, required this.compact});
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notices = ref.watch(liveNoticesProvider);
    return Positioned(
      top: 80,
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

    final card = Material(
      color: scheme.surfaceContainerHigh,
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: hc ? scheme.primary : scheme.outlineVariant,
          width: hc ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: n.deviceId == null
            ? null
            : () {
                ctrl.dismiss(n.id);
                GoRouter.of(context).go('/devices/${n.deviceId}');
              },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          child: Row(
            children: [
              // Zdjęcie osoby z małą ikoną urządzenia w rogu.
              SizedBox(
                width: 40,
                height: 40,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    UserAvatar(label: n.who, url: n.avatarUrl, radius: 18),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: scheme.surfaceContainerHigh, width: 2),
                        ),
                        child: Icon(n.icon, size: 11, color: scheme.onPrimary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            n.who,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700, color: scheme.onSurface),
                          ),
                        ),
                        Text(
                          ' · ${l.noticeNow}',
                          style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                        ),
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
                ),
              ),
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonLabel,
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                icon: Icon(Icons.close, color: scheme.onSurfaceVariant),
                onPressed: () => ctrl.dismiss(n.id),
              ),
            ],
          ),
        ),
      ),
    );

    final announced = Semantics(
      liveRegion: true,
      label: '${n.who}: ${n.what}',
      child: card,
    );

    if (reduceMotion) return announced;
    // Wjazd z prawej z lekkim zanikaniem.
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
