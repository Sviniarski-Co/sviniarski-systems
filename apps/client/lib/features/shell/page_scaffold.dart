import 'package:flutter/material.dart';

/// Wspólny układ strony: przewijana kolumna z maksymalną szerokością
/// i nagłówkiem. Dolny odstęp zostawia miejsce na dymek asystenta.
class PageScaffold extends StatelessWidget {
  const PageScaffold({
    super.key,
    required this.children,
    this.title,
    this.subtitle,
    this.leading,
    this.action,
    this.tabs,
  });

  /// Podmenu sekcji nad tytułem (np. zakładki „Zaawansowane”).
  final Widget? tabs;

  final String? title;
  final String? subtitle;

  /// Np. przycisk „wstecz” przed tytułem.
  final Widget? leading;

  /// Główna akcja strony obok tytułu (np. „Dodaj pokój”).
  final Widget? action;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final pad = narrow ? 16.0 : 32.0;

    final heading = Semantics(
      header: true,
      child: Text(title ?? '', style: text.headlineMedium),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(pad, pad, pad, 112),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (tabs != null) ...[
                Align(alignment: Alignment.centerLeft, child: tabs!),
                const SizedBox(height: 20),
              ],
              if (title != null) ...[
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 12,
                  spacing: 12,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (leading != null) ...[leading!, const SizedBox(width: 8)],
                        Flexible(child: heading),
                      ],
                    ),
                    ?action,
                  ],
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 6),
                  Text(subtitle!,
                      style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant)),
                ],
                const SizedBox(height: 24),
              ],
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}
