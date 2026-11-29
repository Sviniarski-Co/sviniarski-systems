import 'dart:js_interop';

import 'package:web/web.dart' as web;

void webVibrate(int milliseconds) {
  try {
    web.window.navigator.vibrate(milliseconds.toJS);
  } catch (_) {
    // Brak Vibration API albo przeglądarka zablokowała — kliknięcie i tak działa.
  }
}
