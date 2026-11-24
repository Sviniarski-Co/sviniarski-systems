import 'package:intl/intl.dart';

import '../../domain/automation.dart';
import '../../domain/device.dart';
import '../../l10n/gen/app_localizations.dart';
import '../devices/device_controls.dart' show fmtNum;

/// Krótka nazwa dnia tygodnia (1 = poniedziałek) w języku aplikacji.
String weekdayShort(int isoDay, String locale) =>
    DateFormat.E(locale).format(DateTime(2026, 11, 23 + (isoDay - 1))); // 23.11.2026 to poniedziałek

String triggerEventLabel(AppLocalizations l, TriggerEvent e) => switch (e) {
      TriggerEvent.turnsOn => l.trigTurnsOn,
      TriggerEvent.turnsOff => l.trigTurnsOff,
      TriggerEvent.opens => l.trigOpens,
      TriggerEvent.closes => l.trigCloses,
      TriggerEvent.detects => l.trigDetects,
      TriggerEvent.clears => l.trigClears,
      TriggerEvent.above => l.trigAbove,
      TriggerEvent.below => l.trigBelow,
    };

/// Jednostka wartości obserwowanej przez wyzwalacz.
String triggerUnit(Device? d, String? key) => switch (key) {
      'temperature' => '°C',
      'humidity' => '%',
      'power' => 'W',
      _ => d?.unit ?? '',
    };

/// „Codziennie o 22:00”, „Pn, Śr · 22:00”, „Gdy Lampa włączy się”…
String automationSummary(AppLocalizations l, Automation a, List<Device> devices, String locale) {
  final t = a.trigger;
  if (t.kind == TriggerKind.schedule) {
    final days = [...t.days]..sort();
    final when = days.isEmpty || days.length == 7
        ? l.everyDay
        : days.map((d) => weekdayShort(d, locale)).join(', ');
    return '$when · ${t.at}';
  }
  final d = devices.where((x) => x.id == t.deviceId).firstOrNull;
  final options = d == null ? const <TriggerOption>[] : triggerOptionsFor(d);
  final opt = options.where((o) => o.matches(t)).firstOrNull;
  final what = opt == null
      ? '${t.key}'
      : opt.needsNumber
          ? '${triggerEventLabel(l, opt.event)} ${fmtNum((t.value as num?)?.toDouble() ?? 0)} ${triggerUnit(d, t.key)}'.trim()
          : triggerEventLabel(l, opt.event);
  return l.whenDevice(d?.name ?? l.deviceRemoved, what);
}
