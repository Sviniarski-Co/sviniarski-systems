import 'web_vibrate_stub.dart' if (dart.library.js_interop) 'web_vibrate_web.dart' as impl;

/// Krótka wibracja przeglądarki (Vibration API). Działa w Chrome na Androidzie;
/// Safari na iOS i komputery jej nie mają — wtedy nic się nie dzieje.
void webVibrate(int milliseconds) => impl.webVibrate(milliseconds);
