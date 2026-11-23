import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/router.dart';
import '../../core/settings/app_settings.dart';

@immutable
class ChatMessage {
  const ChatMessage({required this.text, required this.fromUser});
  final String text;
  final bool fromUser;
}

/// Polecenie rozpoznane z wiadomości użytkownika.
sealed class AssistantIntent {
  const AssistantIntent();
}

class NavigateIntent extends AssistantIntent {
  const NavigateIntent(this.destination);
  final AppDestination destination;
}

class SettingIntent extends AssistantIntent {
  const SettingIntent(this.apply);
  final void Function(SettingsController c) apply;
}

class UnknownIntent extends AssistantIntent {
  const UnknownIntent();
}

@immutable
class AssistantState {
  const AssistantState({this.open = false, this.messages = const []});
  final bool open;
  final List<ChatMessage> messages;

  AssistantState copyWith({bool? open, List<ChatMessage>? messages}) =>
      AssistantState(
        open: open ?? this.open,
        messages: messages ?? this.messages,
      );
}

final assistantProvider =
    NotifierProvider<AssistantController, AssistantState>(
        AssistantController.new);

class AssistantController extends Notifier<AssistantState> {
  @override
  AssistantState build() => const AssistantState();

  void toggle() => state = state.copyWith(open: !state.open);
  void close() => state = state.copyWith(open: false);

  void addMessage(ChatMessage m) =>
      state = state.copyWith(messages: [...state.messages, m]);
}

/// Lokalny parser poleceń (wersja podglądowa). W fazie 5 zostanie zastąpiony
/// agentem AI w Hubie, który zwróci te same typy intencji jako wywołania narzędzi.
abstract final class IntentParser {
  static String _normalize(String s) {
    const from = 'ąćęłńóśźżäöüß';
    const to = 'acelnoszzaous';
    final buf = StringBuffer();
    for (final ch in s.toLowerCase().split('')) {
      final i = from.indexOf(ch);
      buf.write(i >= 0 ? to[i] : ch);
    }
    return buf.toString();
  }

  static bool _any(String text, List<String> keys) =>
      keys.any((k) => text.contains(k));

  static AssistantIntent parse(String raw) {
    final t = _normalize(raw);
    final off = _any(t, ['wylacz', ' off', 'disable', 'ausschalt', ' aus', 'вимк']);

    // Dostępność
    if (_any(t, ['kontrast', 'contrast', 'контраст'])) {
      return SettingIntent((c) => c.setHighContrast(!off));
    }
    if (_any(t, ['podkresl', 'underline', 'unterstreich', 'підкресл'])) {
      return SettingIntent((c) => c.setUnderlineLinks(!off));
    }
    if (_any(t, ['wieksz', 'larger', 'bigger', 'grosser', 'vergross', 'збільш'])) {
      return SettingIntent((c) => c.changeTextScale(1));
    }
    if (_any(t, ['mniejsz', 'smaller', 'kleiner', 'verklein', 'зменш'])) {
      return SettingIntent((c) => c.changeTextScale(-1));
    }
    if (_any(t, ['czarn', 'black', 'schwarz', 'oled', 'чорн'])) {
      return SettingIntent((c) => c.setThemeMode(AppThemeMode.black));
    }
    if (_any(t, ['ciemn', 'dark', 'dunkel', 'темн'])) {
      return SettingIntent((c) => c.setThemeMode(AppThemeMode.dark));
    }
    if (_any(t, ['jasn', 'light', 'hell', 'світл'])) {
      return SettingIntent((c) => c.setThemeMode(AppThemeMode.light));
    }
    if (_any(t, ['animac', 'animation', 'анімац'])) {
      return SettingIntent((c) => c.setReduceMotion(!off));
    }

    // Nawigacja
    if (_any(t, ['supla', 'ewelink', 'sonoff', 'integra', 'polacz', 'connect',
        'verbind', 'підключ', 'інтегр'])) {
      return const NavigateIntent(AppDestination.integrations);
    }
    if (_any(t, ['automaty', 'automation', 'regul', 'scen', 'автомат'])) {
      return const NavigateIntent(AppDestination.automations);
    }
    if (_any(t, ['urzadz', 'device', 'gerat', 'пристр', 'gniazd', 'przekazn',
        'swiatl', 'lamp'])) {
      return const NavigateIntent(AppDestination.devices);
    }
    if (_any(t, ['pokoj', 'room', 'raum', 'raeum', 'кімнат', 'salon', 'kuchni',
        'sypialn'])) {
      return const NavigateIntent(AppDestination.rooms);
    }
    if (_any(t, ['ustawien', 'setting', 'einstell', 'налашт', 'jezyk',
        'language', 'sprache', 'мов', 'dostepn', 'accessib'])) {
      return const NavigateIntent(AppDestination.settings);
    }
    if (_any(t, ['pulpit', 'dashboard', 'start', 'home', 'головн', 'ubersicht',
        'glown'])) {
      return const NavigateIntent(AppDestination.dashboard);
    }
    return const UnknownIntent();
  }
}
