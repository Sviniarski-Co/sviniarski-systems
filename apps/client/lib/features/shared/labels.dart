import 'package:flutter/material.dart';

import '../../domain/device.dart';
import '../../domain/home.dart';
import '../../l10n/gen/app_localizations.dart';
import '../history/live_notice_host.dart';

String roleLabel(AppLocalizations l, HomeRole r) => switch (r) {
      HomeRole.owner => l.roleOwner,
      HomeRole.admin => l.roleAdmin,
      HomeRole.member => l.roleMember,
      HomeRole.guest => l.roleGuest,
      HomeRole.child => l.roleChild,
    };

String commandLabel(AppLocalizations l, DeviceCommand c) => switch (c.kind) {
      'turn_on' => l.cmdOn,
      'turn_off' => l.cmdOff,
      'toggle' => l.cmdToggle,
      'set_brightness' => l.cmdBrightness(c.value ?? 0),
      'set_position' => c.value == 100
          ? l.cmdOpen
          : c.value == 0
              ? l.cmdClose
              : l.positionOpen(c.value ?? 0),
      'open_close' => l.actionStep,
      'open' => l.actionOpen,
      'close' => l.actionClose,
      'step_by_step' => l.actionStep,
      'up_or_stop' => l.actionOpen,
      'down_or_stop' => l.actionClose,
      'set_color' => '${l.colorLabel} ${c.color ?? ''}',
      'stop' => l.actionStop,
      _ => c.kind,
    };

/// Okno potwierdzenia „Usuń / Anuluj”. Zwraca true po potwierdzeniu.
Future<bool> confirmDialog(BuildContext context, String message, {String? confirm}) async {
  final l = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(confirm ?? l.delete)),
      ],
    ),
  );
  return ok == true;
}

/// Okno z jednym polem tekstowym (np. zmiana nazwy).
Future<String?> textDialog(
  BuildContext context, {
  required String title,
  required String label,
  String initial = '',
}) {
  final l = AppLocalizations.of(context);
  final ctrl = TextEditingController(text: initial);
  final form = GlobalKey<FormState>();
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Form(
        key: form,
        child: TextFormField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(labelText: label),
          validator: (v) => (v?.trim().isEmpty ?? true) ? l.nameRequired : null,
          onFieldSubmitted: (_) {
            if (form.currentState!.validate()) Navigator.pop(c, ctrl.text.trim());
          },
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(l.cancel)),
        FilledButton(
          onPressed: () {
            if (form.currentState!.validate()) Navigator.pop(c, ctrl.text.trim());
          },
          child: Text(l.save),
        ),
      ],
    ),
  );
}

/// Komunikat aplikacji w nowym stylu (mała karta w kolorach motywu).
void showSnack(BuildContext context, String message, {IconData icon = Icons.info_outline}) =>
    showNotice(context, LiveNotice.message(message, icon: icon));

/// Udało się — zielony znaczek.
void showSuccess(BuildContext context, String message, {IconData icon = Icons.check_circle_outline}) =>
    showNotice(context, LiveNotice.message(message, icon: icon, tone: NoticeTone.success));

/// Coś poszło nie tak — czerwony znaczek.
void showError(BuildContext context, String message) =>
    showNotice(context, LiveNotice.message(message, icon: Icons.error_outline, tone: NoticeTone.error));

/// Wykonuje akcję i pokazuje ogólny komunikat, jeśli się nie uda.
Future<void> guarded(BuildContext context, Future<void> Function() action) async {
  final l = AppLocalizations.of(context);
  try {
    await action();
  } catch (_) {
    if (context.mounted) showError(context, l.genericError);
  }
}
