import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../core/auth/auth_repository.dart';
import '../../data/account_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import 'terms_content.dart';
import 'terms_page.dart';

/// Czy trzeba poprosić o akceptację nowej wersji regulaminu.
///  * zaakceptowana wersja starsza niż obecna → tak,
///  * brak wpisu i konto założone przed obecną wersją → tak,
///  * brak wpisu i konto nowsze → nie (zgoda przy zakładaniu konta).
bool termsNeedAcceptance({required String? accepted, required DateTime? accountCreated, String current = termsVersionDate}) {
  if (accepted != null) return accepted.compareTo(current) < 0;
  if (accountCreated == null) return false;
  return accountCreated.toUtc().isBefore(DateTime.parse(current));
}

/// Pilnuje akceptacji regulaminu po jego zmianie (raz na wersję).
class TermsUpdateWatcher extends ConsumerStatefulWidget {
  const TermsUpdateWatcher({super.key});

  @override
  ConsumerState<TermsUpdateWatcher> createState() => _TermsUpdateWatcherState();
}

class _TermsUpdateWatcherState extends ConsumerState<TermsUpdateWatcher> {
  bool _handled = false;

  void _check(UserProfile? profile) {
    if (_handled || profile == null || ref.read(authRepositoryProvider).isDemo) return;
    _handled = true;
    final created = DateTime.tryParse(sb.Supabase.instance.client.auth.currentUser?.createdAt ?? '');
    final repo = ref.read(accountRepositoryProvider);
    if (!termsNeedAcceptance(accepted: profile.termsAccepted, accountCreated: created)) {
      // Nowe konto: zgoda wyrażona przy zakładaniu — zapisujemy wersję.
      if (profile.termsAccepted == null) repo.acceptTerms(termsVersionDate).catchError((_) {});
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _ask(repo);
    });
  }

  Future<void> _ask(AccountRepository repo) async {
    final l = AppLocalizations.of(context);
    final changes = Localizations.localeOf(context).languageCode == 'pl' ? termsChangesPl : termsChangesEn;
    final accepted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.gavel),
        title: Text(l.termsUpdatedTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.termsUpdatedBody(termsVersionDate)),
            const SizedBox(height: 12),
            Text(changes),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => TermsPage.open(context),
              icon: const Icon(Icons.open_in_new),
              label: Text(l.termsTitle),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.signOut)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.termsAccept)),
        ],
      ),
    );
    if (accepted == true) {
      await repo.acceptTerms(termsVersionDate).catchError((_) {});
    } else {
      await ref.read(authRepositoryProvider).signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    _check(ref.watch(profileProvider).value);
    return const SizedBox.shrink();
  }
}
