import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_repository.dart';
import '../../core/router.dart';
import '../../core/settings/app_settings.dart';
import '../../domain/device.dart';
import '../../domain/home.dart';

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

class DeviceIntent extends AssistantIntent {
  const DeviceIntent(this.device, this.command);
  final Device device;
  final DeviceCommand command;
}

class SceneIntent extends AssistantIntent {
  const SceneIntent(this.scene);
  final Scene scene;
}

class RoomIntent extends AssistantIntent {
  const RoomIntent(this.room);
  final Room room;
}

class UnknownIntent extends AssistantIntent {
  const UnknownIntent();
}

@immutable
class AssistantState {
  const AssistantState({this.open = false, this.messages = const [], this.thinking = false});
  final bool open;
  final List<ChatMessage> messages;

  /// Czeka na odpowiedź modelu AI.
  final bool thinking;

  AssistantState copyWith({bool? open, List<ChatMessage>? messages, bool? thinking}) =>
      AssistantState(
        open: open ?? this.open,
        messages: messages ?? this.messages,
        thinking: thinking ?? this.thinking,
      );
}

final assistantProvider =
    NotifierProvider<AssistantController, AssistantState>(
        AssistantController.new);

class AssistantController extends Notifier<AssistantState> {
  @override
  AssistantState build() {
    // Rozmowa należy do użytkownika: przy zmianie konta zaczynamy od zera.
    ref.watch(authUserIdProvider);
    return const AssistantState();
  }

  void toggle() => state = state.copyWith(open: !state.open);
  void close() => state = state.copyWith(open: false);

  void addMessage(ChatMessage m) =>
      state = state.copyWith(messages: [...state.messages, m]);

  void setThinking(bool v) => state = state.copyWith(thinking: v);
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

  static AssistantIntent parse(
    String raw, {
    List<Device> devices = const [],
    List<Scene> scenes = const [],
    List<Room> rooms = const [],
  }) {
    final t = _normalize(raw);

    // Sceny (przed urządzeniami: „włącz scenę Dobranoc” to scena, nie lampa)
    final scene = _bestByName(t, scenes, (s) => s.name);
    if (scene != null &&
        (_any(t, _sceneWords) || _normalize(scene.name).trim() == t.trim())) {
      return SceneIntent(scene);
    }
    final off = _any(t, ['wylacz', ' off', 'disable', 'ausschalt', ' aus', 'вимк']);

    // Sterowanie urządzeniami (wymaga słowa akcji i pasującej nazwy)
    final device = _deviceCommand(t, devices);
    if (device != null) return device;

    // Dostępność. Motyw i rozmiar tekstu tylko z wyraźnym słowem kluczowym,
    // inaczej „przyciemnij światło” zmieniłoby motyw aplikacji.
    final words = t.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    final aboutTheme = _any(t, _themeWords);
    final aboutText = _any(t, _textWords);
    if (_any(t, ['kontrast', 'contrast', 'контраст'])) {
      return SettingIntent((c) => c.setHighContrast(!off));
    }
    if (_any(t, ['podkresl', 'underline', 'unterstreich', 'підкресл'])) {
      return SettingIntent((c) => c.setUnderlineLinks(!off));
    }
    if (aboutText && _any(t, ['wieksz', 'powieksz', 'larger', 'bigger', 'grosser', 'vergross', 'збільш'])) {
      return SettingIntent((c) => c.changeTextScale(1));
    }
    if (aboutText && _any(t, ['mniejsz', 'smaller', 'kleiner', 'verklein', 'зменш'])) {
      return SettingIntent((c) => c.changeTextScale(-1));
    }
    if (aboutTheme && _any(t, ['czarn', 'black', 'schwarz', 'oled', 'чорн'])) {
      return SettingIntent((c) => c.setThemeMode(AppThemeMode.black));
    }
    if (aboutTheme && _any(t, ['ciemn', 'dark', 'dunkel', 'темн'])) {
      return SettingIntent((c) => c.setThemeMode(AppThemeMode.dark));
    }
    if (aboutTheme && _any(t, ['jasn', 'light', 'hell', 'світл'])) {
      return SettingIntent((c) => c.setThemeMode(AppThemeMode.light));
    }
    if (_any(t, ['animac', 'animation', 'анімац'])) {
      return SettingIntent((c) => c.setReduceMotion(!off));
    }

    // Pokoje: „pokaż kuchnię”, „przejdź do salonu”
    final room = _bestByName(t, rooms, (r) => r.name);
    if (room != null && (_any(t, _showWords) || _normalize(room.name).trim() == t.trim())) {
      return RoomIntent(room);
    }

    // Integracje: „połącz Supla” to samo w sobie polecenie.
    if (_any(t, ['supla', 'ewelink', 'sonoff', 'integra', 'polacz', 'connect',
        'verbind', 'підключ', 'інтегр'])) {
      return const NavigateIntent(AppDestination.integrations);
    }

    // Pozostała nawigacja tylko przy słowie „pokaż/przejdź…” albo samej nazwie
    // sekcji (1–2 słowa). Resztę zdań rozumie asystent AI.
    if (!_any(t, _showWords) && words > 2) return const UnknownIntent();
    if (_any(t, ['automaty', 'automation', 'regul', 'rule', 'автомат', 'правил'])) {
      return const NavigateIntent(AppDestination.automations);
    }
    if (_any(t, ['scen', 'szene', 'сцен'])) {
      return const NavigateIntent(AppDestination.scenes);
    }
    if (_any(t, ['histori', 'history', 'verlauf', 'істор'])) {
      return const NavigateIntent(AppDestination.history);
    }
    if (_any(t, ['urzadz', 'device', 'gerat', 'пристр'])) {
      return const NavigateIntent(AppDestination.devices);
    }
    if (_any(t, ['pokoj', 'room', 'raum', 'raeum', 'кімнат'])) {
      return const NavigateIntent(AppDestination.rooms);
    }
    if (_any(t, ['konto', 'konta', 'account', 'profil', 'haslo', 'password', 'passwort',
        'акаунт', 'профіл', 'парол'])) {
      return const NavigateIntent(AppDestination.account);
    }
    if (_any(t, ['ustawien', 'setting', 'einstell', 'налашт'])) {
      return const NavigateIntent(AppDestination.settings);
    }
    if (_any(t, ['pulpit', 'dashboard', 'ubersicht', 'головн', 'glown'])) {
      return const NavigateIntent(AppDestination.dashboard);
    }
    return const UnknownIntent();
  }

  static const _themeWords = ['tryb', 'motyw', 'theme', 'mode', 'modus', 'design', 'тема', 'режим'];
  static const _textWords = ['tekst', 'czcionk', 'liter', 'napis', 'text', 'font', 'schrift', 'текст', 'шрифт', 'букв'];
  static const _sceneWords = ['scen', 'uruchom', 'run ', 'start', 'aktywuj', 'activate', 'szene', 'сцен', 'запуст'];
  static const _showWords = ['pokaz', 'przejdz', 'idz do', 'otworz', 'zabierz', 'show', 'go to', 'open', 'take me', 'zeig', 'geh zu', 'offne', 'oeffne', 'покаж', 'перейд', 'відкр'];

  /// Element, którego nazwa najlepiej pasuje do tekstu (po rdzeniach słów).
  static T? _bestByName<T>(String t, List<T> items, String Function(T) name) {
    final textStems = _stems(t).toSet();
    T? best;
    var bestScore = 0;
    for (final item in items) {
      final score = _stems(_normalize(name(item))).where(textStems.contains).length;
      if (score > bestScore) {
        best = item;
        bestScore = score;
      }
    }
    return best;
  }

  static const _onWords = ['wlacz', 'zapal', 'turn on', 'switch on', 'einschalt', 'mach an', 'увімкн'];
  static const _offWords = ['wylacz', 'zgas', 'turn off', 'switch off', 'ausschalt', 'mach aus', 'вимкн'];
  static const _openWords = ['otworz', 'podnies', 'odslon', 'open', 'offne', 'oeffne', 'відкр', 'відчин'];
  static const _closeWords = ['zamknij', 'opusc', 'zaslon', 'close', 'schliess', 'закр', 'зачин'];

  /// Rdzenie słów (4 litery), aby „salonie” pasowało do „Salon”,
  /// a „bramę” do „Brama”.
  static Iterable<String> _stems(String s) => s
      .split(RegExp(r'[^a-z0-9Ѐ-ӿ]+'))
      .where((w) => w.length >= 4)
      .map((w) => w.substring(0, 4));

  static AssistantIntent? _deviceCommand(String t, List<Device> devices) {
    if (devices.isEmpty) return null;
    final wantsOn = _any(t, _onWords);
    final wantsOff = _any(t, _offWords);
    final wantsOpen = _any(t, _openWords);
    final wantsClose = _any(t, _closeWords);
    if (!(wantsOn || wantsOff || wantsOpen || wantsClose)) return null;

    final textStems = _stems(t).toSet();
    Device? best;
    var bestScore = 0;
    for (final d in devices) {
      final score = _stems(_normalize(d.name)).where(textStems.contains).length;
      final fits = (wantsOn || wantsOff)
          ? d.type.isSwitchable
          : d.type == DeviceType.rollerShutter || d.type == DeviceType.gate;
      final total = score * 2 + (fits && score > 0 ? 1 : 0);
      if (total > bestScore) {
        best = d;
        bestScore = total;
      }
    }
    if (best == null) return null;

    final DeviceCommand? command = switch (best.type) {
      DeviceType.rollerShutter when wantsOpen || wantsOn => const DeviceCommand.setPosition(100),
      DeviceType.rollerShutter when wantsClose || wantsOff => const DeviceCommand.setPosition(0),
      DeviceType.gate => const DeviceCommand.openClose(),
      _ when best.type.isSwitchable && wantsOff => const DeviceCommand.turnOff(),
      _ when best.type.isSwitchable && wantsOn => const DeviceCommand.turnOn(),
      _ => null,
    };
    return command == null ? null : DeviceIntent(best, command);
  }
}
