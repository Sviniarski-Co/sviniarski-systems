import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/settings/app_settings.dart';

/// Głos asystenta: rozpoznawanie mowy (mikrofon) i czytanie odpowiedzi.
/// Na webie korzysta z mechanizmów przeglądarki (Chrome, Edge, Safari),
/// na telefonach — z systemowych. Nagrania nie trafiają do Sviniarski.
@immutable
class VoiceState {
  const VoiceState({this.listening = false, this.speakReplies = false, this.available = true});
  final bool listening;

  /// Czytać odpowiedzi asystenta na głos (zapamiętane na urządzeniu).
  final bool speakReplies;

  /// Czy urządzenie / przeglądarka obsługuje rozpoznawanie mowy.
  final bool available;

  VoiceState copyWith({bool? listening, bool? speakReplies, bool? available}) => VoiceState(
        listening: listening ?? this.listening,
        speakReplies: speakReplies ?? this.speakReplies,
        available: available ?? this.available,
      );
}

/// Język mowy z języka aplikacji.
String speechLocale(String languageCode) => switch (languageCode) {
      'en' => 'en-US',
      'de' => 'de-DE',
      'uk' => 'uk-UA',
      _ => 'pl-PL',
    };

class VoiceController extends Notifier<VoiceState> {
  static const _speakKey = 'assistantSpeakReplies';
  final _stt = SpeechToText();
  final _tts = FlutterTts();
  bool _ready = false;

  SharedPreferences get _prefs => ref.read(sharedPrefsProvider);

  @override
  VoiceState build() {
    ref.onDispose(() {
      _stt.cancel();
      _tts.stop();
    });
    return VoiceState(speakReplies: _prefs.getBool(_speakKey) ?? false);
  }

  void setSpeakReplies(bool value) {
    _prefs.setBool(_speakKey, value);
    if (!value) _tts.stop();
    state = state.copyWith(speakReplies: value);
  }

  /// Słucha jednego polecenia; tekst na bieżąco trafia do [onText],
  /// a po zakończeniu wypowiedzi — do [onDone].
  Future<void> listen({
    required String languageCode,
    required void Function(String text) onText,
    required void Function(String text) onDone,
  }) async {
    if (state.listening) {
      await stop();
      return;
    }
    await _tts.stop();
    if (!_ready) {
      _ready = await _stt.initialize(
        onStatus: (s) {
          if (s == 'done' || s == 'notListening') state = state.copyWith(listening: false);
        },
        onError: (_) => state = state.copyWith(listening: false),
      );
      if (!_ready) {
        state = state.copyWith(available: false);
        return;
      }
    }
    state = state.copyWith(listening: true);
    await _stt.listen(
      listenOptions: SpeechListenOptions(
        localeId: speechLocale(languageCode),
        partialResults: true,
        cancelOnError: true,
      ),
      onResult: (r) {
        onText(r.recognizedWords);
        if (r.finalResult) {
          state = state.copyWith(listening: false);
          if (r.recognizedWords.trim().isNotEmpty) onDone(r.recognizedWords.trim());
        }
      },
    );
  }

  Future<void> stop() async {
    await _stt.stop();
    state = state.copyWith(listening: false);
  }

  /// Czyta odpowiedź asystenta (bez znaczków ✓ i list wykonanych akcji).
  Future<void> speak(String text, String languageCode) async {
    if (!state.speakReplies) return;
    final clean = text.split('\n').where((line) => !line.startsWith('✓')).join('. ').trim();
    if (clean.isEmpty) return;
    try {
      await _tts.setLanguage(speechLocale(languageCode));
      await _tts.stop();
      await _tts.speak(clean);
    } catch (e) {
      debugPrint('tts: $e');
    }
  }
}

final voiceProvider = NotifierProvider<VoiceController, VoiceState>(VoiceController.new);
