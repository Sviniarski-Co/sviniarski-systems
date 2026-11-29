import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/settings/app_settings.dart';
import '../../data/device_control.dart';
import '../../core/router.dart';
import '../../data/home_context.dart';
import '../../data/home_repository.dart';
import '../../data/hub_client.dart';
import '../shared/labels.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/brand.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shell/brand_mark.dart';
import 'assistant_controller.dart';
import 'voice.dart';

/// Dymek asystenta w prawym dolnym rogu.
class AssistantBubble extends ConsumerWidget {
  const AssistantBubble({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final open = ref.watch(assistantProvider.select((s) => s.open));
    final tokens = Theme.of(context).extension<BrandTokens>()!;
    final scheme = Theme.of(context).colorScheme;

    return Tooltip(
      message: open ? l.assistantClose : l.assistantOpen,
      child: Semantics(
        button: true,
        label: open ? l.assistantClose : l.assistantOpen,
        excludeSemantics: true,
        child: Material(
          elevation: tokens.isHighContrast ? 0 : 8,
          shadowColor: Brand.navy.withValues(alpha: 0.4),
          shape: CircleBorder(
            side: tokens.isHighContrast
                ? const BorderSide(color: Brand.hcYellow, width: 3)
                : BorderSide.none,
          ),
          color: tokens.isHighContrast ? Brand.hcBlack : scheme.primary,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: ref.read(assistantProvider.notifier).toggle,
            child: SizedBox(
              width: 64,
              height: 64,
              child: Icon(
                open ? Icons.close : Icons.auto_awesome,
                size: 28,
                color: tokens.isHighContrast ? Brand.hcYellow : scheme.onPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AssistantPanel extends ConsumerStatefulWidget {
  const AssistantPanel({super.key});

  @override
  ConsumerState<AssistantPanel> createState() => _AssistantPanelState();
}

class _AssistantPanelState extends ConsumerState<AssistantPanel> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    final l = AppLocalizations.of(context);
    final ctrl = ref.read(assistantProvider.notifier);
    ctrl.addMessage(ChatMessage(text: text, fromUser: true));
    _input.clear();

    final devices = ref.read(homeDevicesProvider).value ?? const [];
    final String? reply = switch (IntentParser.parse(
      text,
      devices: devices,
      scenes: ref.read(scenesProvider),
      rooms: ref.read(roomsProvider),
    )) {
      SceneIntent(:final scene) => () {
          ref.read(deviceControlProvider).runScene(scene, devices).then((r) {
            if (r.failed > 0) {
              ctrl.addMessage(ChatMessage(
                  text: l.sceneRanPartial(scene.name, r.failed, r.total), fromUser: false));
            }
          }).catchError((_) {
            ctrl.addMessage(ChatMessage(text: l.commandFailed, fromUser: false));
          });
          return l.assistantSceneDone(scene.name);
        }(),
      RoomIntent(:final room) => () {
          context.go('/rooms/${room.id}');
          return l.assistantNavigating(room.name);
        }(),
      NavigateIntent(:final destination) => () {
          context.go(destination.path);
          return l.assistantNavigating(destination.label(l));
        }(),
      SettingIntent(:final apply) => () {
          apply(ref.read(settingsProvider.notifier));
          return l.assistantDone;
        }(),
      DeviceIntent(:final device, :final command) => () {
          ref.read(deviceControlProvider).send(device, command).catchError((_) {
            ctrl.addMessage(ChatMessage(text: l.commandFailed, fromUser: false));
          });
          return l.assistantDeviceDone(device.name);
        }(),
      UnknownIntent() => null,
    };
    if (reply != null) {
      ctrl.addMessage(ChatMessage(text: reply, fromUser: false));
    } else {
      // Lokalny parser nie zrozumiał – pytamy model AI przez Hub.
      _askAi();
    }
    _focus.requestFocus();
    _scrollDown();
  }

  Future<void> _askAi() async {
    final l = AppLocalizations.of(context);
    final ctrl = ref.read(assistantProvider.notifier);
    final home = ref.read(currentHomeProvider);
    if (home == null) {
      ctrl.addMessage(ChatMessage(text: l.assistantNotUnderstood, fromUser: false));
      return;
    }
    final all = ref.read(assistantProvider).messages;
    final history = [
      for (final m in all.skip(all.length > 10 ? all.length - 10 : 0)) (fromUser: m.fromUser, text: m.text),
    ];
    ctrl.setThinking(true);
    _scrollDown();
    try {
      final r = await ref.read(homeRepositoryProvider).askAssistant(
            homeId: home.id,
            locale: Localizations.localeOf(context).languageCode,
            messages: history,
          );
      if (!mounted) return;
      for (final a in r.actions) {
        _applyClientAction(a);
      }
      // Co Hub faktycznie wykonał – użytkownik widzi prawdę, nie tylko deklarację modelu.
      final notes = [
        for (final d in r.done)
          '✓ ${d.name}${d.command == null ? ' (${l.scenesTitle.toLowerCase()})' : ': ${commandLabel(l, d.command!).toLowerCase()}'}',
        if (r.denied > 0) l.assistantNoPermission,
        if (r.failed > 0) l.assistantActionsFailed(r.failed),
      ];
      ctrl.addMessage(ChatMessage(
        text: [if (r.reply.isNotEmpty) r.reply else l.assistantDone, ...notes].join('\n'),
        fromUser: false,
      ));
    } on HubException catch (e) {
      ctrl.addMessage(ChatMessage(
        text: switch (e.code) {
          'rate_limited' || 'ai_quota_exceeded' => l.assistantRateLimited,
          'ai_not_configured' => l.assistantNotUnderstood,
          _ => l.assistantAiUnavailable,
        },
        fromUser: false,
      ));
    } catch (_) {
      ctrl.addMessage(ChatMessage(text: l.assistantAiUnavailable, fromUser: false));
    } finally {
      ctrl.setThinking(false);
      _scrollDown();
    }
  }

  void _applyClientAction(AssistantClientAction a) {
    final settings = ref.read(settingsProvider.notifier);
    switch (a) {
      case AssistantNavigate(:final screen, :final roomId):
        if (roomId != null) {
          context.go('/rooms/$roomId');
        } else {
          context.go(switch (screen) {
            'rooms' => AppDestination.rooms.path,
            'devices' => AppDestination.devices.path,
            'scenes' => AppDestination.scenes.path,
            'automations' => AppDestination.automations.path,
            'history' => AppDestination.history.path,
            'integrations' => AppDestination.integrations.path,
            'settings' => AppDestination.settings.path,
            'account' => AppDestination.account.path,
            _ => AppDestination.dashboard.path,
          });
        }
      case AssistantSetting(:final name, :final value):
        switch (name) {
          case 'high_contrast':
            settings.setHighContrast(value ?? true);
          case 'underline':
            settings.setUnderlineLinks(value ?? true);
          case 'reduce_motion':
            settings.setReduceMotion(value ?? true);
          case 'text_larger':
            settings.changeTextScale(1);
          case 'text_smaller':
            settings.changeTextScale(-1);
          case 'theme_light':
            settings.setThemeMode(AppThemeMode.light);
          case 'theme_dark':
            settings.setThemeMode(AppThemeMode.dark);
          case 'theme_black':
            settings.setThemeMode(AppThemeMode.black);
        }
    }
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final tokens = Theme.of(context).extension<BrandTokens>()!;
    final messages = ref.watch(assistantProvider.select((s) => s.messages));
    final thinking = ref.watch(assistantProvider.select((s) => s.thinking));
    final voice = ref.watch(voiceProvider);
    // Nowa odpowiedź asystenta — przeczytaj ją na głos, jeśli włączone.
    ref.listen(assistantProvider.select((s) => s.messages.length), (prev, next) {
      final list = ref.read(assistantProvider).messages;
      if (next > (prev ?? 0) && list.isNotEmpty && !list.last.fromUser) {
        ref.read(voiceProvider.notifier).speak(list.last.text, Localizations.localeOf(context).languageCode);
      }
    });
    final all = [
      ChatMessage(text: l.assistantGreeting, fromUser: false),
      ...messages,
      if (thinking) ChatMessage(text: l.assistantThinking, fromUser: false),
    ];

    return Material(
      elevation: tokens.isHighContrast ? 0 : 16,
      shadowColor: Colors.black.withValues(alpha: 0.35),
      color: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: tokens.cardBorder, width: tokens.isHighContrast ? 2 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Nagłówek
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: tokens.heroGradient),
              border: tokens.isHighContrast
                  ? const Border(bottom: BorderSide(color: Brand.hcYellow, width: 2))
                  : null,
            ),
            child: Row(
              children: [
                const BrandMark(size: 30, showText: false, onDarkBackground: true),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.assistantTitle,
                          style: TextStyle(
                            color: tokens.onHero,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          )),
                      Text(l.assistantSubtitle,
                          style: TextStyle(
                            color: tokens.onHero.withValues(alpha: 0.75),
                            fontSize: 12,
                          )),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: voice.speakReplies ? l.voiceRepliesOff : l.voiceRepliesOn,
                  color: tokens.onHero,
                  isSelected: voice.speakReplies,
                  onPressed: () => ref.read(voiceProvider.notifier).setSpeakReplies(!voice.speakReplies),
                  icon: const Icon(Icons.volume_off_outlined),
                  selectedIcon: const Icon(Icons.volume_up),
                ),
                IconButton(
                  tooltip: l.assistantClose,
                  color: tokens.onHero,
                  onPressed: ref.read(assistantProvider.notifier).close,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          // Wiadomości
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: ListView.separated(
                controller: _scroll,
                padding: const EdgeInsets.all(16),
                itemCount: all.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _Bubble(
                  message: all[i],
                  pending: thinking && i == all.length - 1,
                ),
              ),
            ),
          ),
          // Pole wpisywania
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    focusNode: _focus,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(hintText: voice.listening ? l.voiceListening : l.assistantHint),
                  ),
                ),
                const SizedBox(width: 8),
                if (voice.available) ...[
                  IconButton(
                    tooltip: voice.listening ? l.voiceStop : l.voiceSpeak,
                    isSelected: voice.listening,
                    onPressed: () => ref.read(voiceProvider.notifier).listen(
                          languageCode: Localizations.localeOf(context).languageCode,
                          onText: (t) => _input.text = t,
                          onDone: (_) => _send(),
                        ),
                    icon: const Icon(Icons.mic_none),
                    selectedIcon: Icon(Icons.mic, color: Theme.of(context).colorScheme.error),
                    style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
                  ),
                  const SizedBox(width: 4),
                ],
                IconButton.filled(
                  tooltip: l.assistantSend,
                  onPressed: _send,
                  icon: const Icon(Icons.arrow_upward),
                  style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, this.pending = false});
  final ChatMessage message;

  /// „Myślę…” – odpowiedź AI w drodze.
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = Theme.of(context).extension<BrandTokens>()!;
    final user = message.fromUser;
    final bg = tokens.isHighContrast
        ? (user ? Brand.hcYellow : Brand.hcBlack)
        : (user ? scheme.primary : scheme.surfaceContainer);
    final fg = tokens.isHighContrast
        ? (user ? Brand.hcBlack : Brand.hcYellow)
        : (user ? scheme.onPrimary : scheme.onSurface);

    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: bg,
            border: tokens.isHighContrast
                ? Border.all(color: Brand.hcYellow, width: 2)
                : null,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(user ? 18 : 4),
              bottomRight: Radius.circular(user ? 4 : 18),
            ),
          ),
          child: pending
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                    ),
                    const SizedBox(width: 10),
                    Text(message.text, style: TextStyle(color: fg, height: 1.4)),
                  ],
                )
              : Text(message.text, style: TextStyle(color: fg, height: 1.4)),
        ),
      ),
    );
  }
}
