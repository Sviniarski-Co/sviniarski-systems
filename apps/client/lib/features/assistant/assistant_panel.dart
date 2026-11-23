import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/settings/app_settings.dart';
import '../../data/device_control.dart';
import '../../data/home_context.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/brand.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shell/brand_mark.dart';
import 'assistant_controller.dart';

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
    final reply = switch (IntentParser.parse(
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
      UnknownIntent() => l.assistantNotUnderstood,
    };
    ctrl.addMessage(ChatMessage(text: reply, fromUser: false));
    _focus.requestFocus();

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
    final all = [ChatMessage(text: l.assistantGreeting, fromUser: false), ...messages];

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
                      Text(l.assistantPreview,
                          style: TextStyle(
                            color: tokens.onHero.withValues(alpha: 0.75),
                            fontSize: 12,
                          )),
                    ],
                  ),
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
                itemBuilder: (_, i) => _Bubble(message: all[i]),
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
                    decoration: InputDecoration(hintText: l.assistantHint),
                  ),
                ),
                const SizedBox(width: 8),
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
  const _Bubble({required this.message});
  final ChatMessage message;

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
          child: Text(message.text, style: TextStyle(color: fg, height: 1.4)),
        ),
      ),
    );
  }
}
