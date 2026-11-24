import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/gen/app_localizations.dart';
import '../shell/brand_mark.dart';
import 'terms_content.dart';

/// Otwiera politykę prywatności na stronie firmy (nowa karta na webie).
Future<void> openPrivacyPolicy() =>
    launchUrl(Uri.parse(privacyPolicyUrl), webOnlyWindowName: '_blank');

/// Regulamin – dostępny zawsze, także przed zalogowaniem (`/terms`).
class TermsPage extends StatelessWidget {
  const TermsPage({super.key});

  static const path = '/terms';

  /// Otwiera regulamin nad bieżącym ekranem (wstecz wraca na miejsce).
  static void open(BuildContext context) => context.push(path);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final doc = termsFor(Localizations.localeOf(context).languageCode);
    final narrow = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.termsTitle),
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
      ),
      body: SelectionArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(narrow ? 16 : 32, 24, narrow ? 16 : 32, 48),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BrandMark(size: 40),
                  const SizedBox(height: 20),
                  Semantics(
                    header: true,
                    child: Text(doc.title, style: text.headlineSmall),
                  ),
                  const SizedBox(height: 6),
                  Text(doc.effectiveLabel,
                      style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                  if (l.termsOnlyInEnglish.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(l.termsOnlyInEnglish,
                        style: text.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
                  ],
                  const SizedBox(height: 16),
                  Text(doc.intro, style: text.bodyLarge),
                  for (final s in doc.sections) ...[
                    const SizedBox(height: 24),
                    Semantics(
                      header: true,
                      child: Text(s.title, style: text.titleMedium),
                    ),
                    for (final (i, p) in s.paragraphs.indexed)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 28,
                              child: Text('${i + 1}.', style: text.bodyLarge),
                            ),
                            Expanded(child: Text(p, style: text.bodyLarge)),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// „Korzystając z aplikacji, akceptujesz Regulamin” – z linkiem.
class TermsAcceptNotice extends StatelessWidget {
  const TermsAcceptNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final muted = text.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    Widget link(String label, VoidCallback onTap) => InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              label,
              style: text.bodySmall?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.underline,
                decorationColor: scheme.primary,
              ),
            ),
          ),
        );
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('${l.termsAcceptPrefix} ', style: muted),
        link(l.termsTitle, () => TermsPage.open(context)),
        Text('  ·  ', style: muted),
        link(l.privacyTitle, openPrivacyPolicy),
      ],
    );
  }
}
