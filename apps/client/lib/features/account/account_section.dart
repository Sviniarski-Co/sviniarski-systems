import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../core/auth/auth_repository.dart';
import '../../data/account_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shared/email_text.dart';
import '../shared/labels.dart';
import 'user_avatar.dart';

/// Ustawienia konta: zdjęcie, nick, e-mail, hasło, wylogowanie.
class AccountSection extends ConsumerStatefulWidget {
  const AccountSection({super.key});

  @override
  ConsumerState<AccountSection> createState() => _AccountSectionState();
}

class _AccountSectionState extends ConsumerState<AccountSection> {
  final _nick = TextEditingController();
  final _nickForm = GlobalKey<FormState>();
  String? _loadedNickFor;
  bool _busyPhoto = false;
  bool _busyNick = false;

  @override
  void dispose() {
    _nick.dispose();
    super.dispose();
  }

  AccountRepository get _repo => ref.read(accountRepositoryProvider);

  Future<void> _pickPhoto() async {
    final l = AppLocalizations.of(context);
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty) return;
    final f = files.first;
    setState(() => _busyPhoto = true);
    try {
      final bytes = await f.xFile.readAsBytes();
      await _repo.uploadAvatar(bytes, f.extension ?? 'jpg');
      if (mounted) showSuccess(context, l.photoUpdated);
    } on PhotoTooLargeException {
      if (mounted) showError(context, l.photoTooLarge);
    } catch (_) {
      if (mounted) showError(context, l.genericError);
    } finally {
      if (mounted) setState(() => _busyPhoto = false);
    }
  }

  Future<void> _saveNick() async {
    final l = AppLocalizations.of(context);
    if (!_nickForm.currentState!.validate()) return;
    setState(() => _busyNick = true);
    await guarded(context, () async {
      await _repo.updateNickname(_nick.text);
      if (mounted) showSuccess(context, l.saved);
    });
    if (mounted) setState(() => _busyNick = false);
  }

  Future<void> _changeEmail(String current) async {
    final l = AppLocalizations.of(context);
    final email = await textDialog(context, title: l.changeEmail, label: l.newEmail, initial: current);
    if (email == null || email == current || !mounted) return;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      showError(context, l.emailInvalid);
      return;
    }
    try {
      await _repo.changeEmail(email);
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text(l.changeEmail),
            content: Text(l.emailChangeSent(email)),
            actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
          ),
        );
      }
    } catch (e) {
      if (mounted) showError(context, l.genericError);
    }
  }

  Future<void> _changePassword() async {
    await showDialog<void>(context: context, builder: (_) => _PasswordDialog(repo: _repo));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final auth = ref.watch(authRepositoryProvider);
    // Zanim profil dotrze z bazy, pokazujemy dane z logowania — bez paska
    // ładowania. Nick, zdjęcie i ustawienia uzupełnią się same.
    final user = auth.currentUser;
    final loaded = ref.watch(profileProvider).value;
    final profile = loaded ??
        (user == null ? null : UserProfile(id: user.id, email: user.email, displayName: user.displayName));
    if (profile == null) return const SizedBox.shrink();

    // Pole nicku wypełniamy dopiero prawdziwym profilem z bazy.
    if (loaded != null && _loadedNickFor != loaded.id) {
      _loadedNickFor = loaded.id;
      _nick.text = loaded.displayName ?? '';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Zdjęcie
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 20,
          runSpacing: 12,
          children: [
            UserAvatar(label: profile.label, url: profile.avatarUrl, radius: 40),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(profile.label, style: text.titleLarge),
                Text(breakableEmail(profile.email), style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton.tonalIcon(
                    onPressed: _busyPhoto ? null : _pickPhoto,
                    icon: _busyPhoto
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.photo_camera_outlined),
                    label: Text(l.changePhoto),
                  ),
                  if (profile.avatarUrl != null)
                    TextButton.icon(
                      onPressed: _busyPhoto ? null : () => guarded(context, _repo.removeAvatar),
                      icon: const Icon(Icons.delete_outline),
                      label: Text(l.removePhoto),
                    ),
                ]),
                const SizedBox(height: 4),
                Text(l.photoHint, style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
              ],
            ),
          ],
        ),
        const Divider(height: 36),
        // Nick
        Form(
          key: _nickForm,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _nick,
                  maxLength: 40,
                  decoration: InputDecoration(labelText: l.nickname, helperText: l.nicknameHint),
                  validator: (v) {
                    final t = v?.trim() ?? '';
                    return t.length < 2 || t.length > 40 ? l.nicknameInvalid : null;
                  },
                  onFieldSubmitted: (_) => _saveNick(),
                ),
              ),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: FilledButton(onPressed: _busyNick ? null : _saveNick, child: Text(l.save)),
              ),
            ],
          ),
        ),
        const Divider(height: 36),
        // E-mail i hasło
        _SettingRow(
          icon: Icons.alternate_email,
          title: l.email,
          value: breakableEmail(profile.email),
          action: OutlinedButton(
            onPressed: auth.isDemo ? null : () => _changeEmail(profile.email),
            child: Text(l.changeEmail),
          ),
        ),
        _SettingRow(
          icon: Icons.lock_outline,
          title: l.password,
          value: _repo.hasPassword ? '••••••••' : l.noPasswordYet,
          action: OutlinedButton(
            onPressed: auth.isDemo ? null : _changePassword,
            child: Text(_repo.hasPassword ? l.changePassword : l.setPassword),
          ),
        ),
        if (!auth.isDemo)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.key_outlined),
            title: Text(l.signInMethods),
            // Jedno konto = jeden e-mail; tu widać, którymi platformami można wejść.
            subtitle: Text({
              for (final i in sb.Supabase.instance.client.auth.currentUser?.identities ?? const <sb.UserIdentity>[])
                SocialProvider.labelOf(i.provider),
            }.join(' · ')),
          ),
        const SizedBox(height: 12),
        Text(l.syncedSettingsNote, style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: auth.signOut,
            icon: const Icon(Icons.logout),
            label: Text(l.signOut),
          ),
        ),
        if (!auth.isDemo) ...[
          const Divider(height: 40),
          Text(l.deleteAccountTitle, style: text.titleMedium?.copyWith(color: scheme.error)),
          const SizedBox(height: 6),
          Text(l.deleteAccountInfo, style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: scheme.error, side: BorderSide(color: scheme.error)),
              onPressed: () => showDialog<void>(context: context, builder: (_) => _DeleteAccountDialog(repo: _repo)),
              icon: const Icon(Icons.delete_forever_outlined),
              label: Text(l.deleteAccount),
            ),
          ),
        ],
      ],
    );
  }
}

/// Usunięcie konta: ostrzeżenie, hasło (jeśli konto je ma), potwierdzenie.
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({required this.repo});
  final AccountRepository repo;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _password = TextEditingController();
  bool _understood = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repo.deleteAccount(widget.repo.hasPassword ? _password.text : null);
      if (mounted) Navigator.pop(context);
    } on WrongPasswordException {
      if (mounted) setState(() => _error = l.linkWrongPassword);
    } catch (_) {
      if (mounted) setState(() => _error = l.genericError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final needsPassword = widget.repo.hasPassword;
    final ready = _understood && (!needsPassword || _password.text.isNotEmpty);
    return AlertDialog(
      icon: Icon(Icons.warning_amber_rounded, color: scheme.error),
      title: Text(l.deleteAccountTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.deleteAccountWarning),
            const SizedBox(height: 12),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _understood,
              onChanged: (v) => setState(() => _understood = v ?? false),
              title: Text(l.deleteAccountConfirm),
            ),
            if (needsPassword)
              TextField(
                controller: _password,
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(labelText: l.password, prefixIcon: const Icon(Icons.lock_outline)),
              ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: scheme.error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
          onPressed: _busy || !ready ? null : _delete,
          child: Text(l.deleteAccountForever),
        ),
      ],
    );
  }
}

/// Wiersz „E-mail” / „Hasło”: ikona, etykieta, wartość i przycisk.
/// Na wąskim ekranie przycisk schodzi pod wartość, żeby adres e-mail
/// miał całą szerokość zamiast łamać się co kilka liter.
class _SettingRow extends StatelessWidget {
  const _SettingRow({required this.icon, required this.title, required this.value, required this.action});

  final IconData icon;
  final String title;
  final String value;
  final Widget action;

  static const _narrow = 440.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(builder: (context, c) {
      final below = c.maxWidth < _narrow;
      final info = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: text.bodyLarge),
          Text(value, style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
          if (below) ...[const SizedBox(height: 8), action],
        ],
      );
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: below ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          children: [
            Padding(
              padding: EdgeInsets.only(top: below ? 2 : 0),
              child: Icon(icon, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(width: 16),
            Expanded(child: info),
            if (!below) ...[const SizedBox(width: 12), action],
          ],
        ),
      );
    });
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.repo});
  final AccountRepository repo;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();
  bool _busy = false;
  bool _codeSent = false;
  String? _error;

  /// Konto bez hasła (np. założone przez Google) potwierdza się kodem z e-maila.
  bool get _hasPassword => widget.repo.hasPassword;

  Future<void> _sendCode() async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repo.sendPasswordCode();
      if (mounted) setState(() => _codeSent = true);
    } catch (_) {
      if (mounted) setState(() => _error = l.genericError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_hasPassword) {
        await widget.repo.changePassword(_current.text, _next.text);
      } else {
        await widget.repo.setPassword(_next.text, _current.text);
      }
      if (!mounted) return;
      showSuccess(context, l.passwordChanged, icon: Icons.lock_reset);
      Navigator.pop(context);
    } on WrongPasswordException {
      setState(() => _error = l.wrongPassword);
    } on WrongCodeException {
      setState(() => _error = l.wrongEmailCode);
    } catch (_) {
      setState(() => _error = l.genericError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget field(TextEditingController c, String label, String? Function(String?) validator, List<String> hints) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextFormField(
            controller: c,
            obscureText: true,
            autofillHints: hints,
            decoration: InputDecoration(labelText: label),
            validator: validator,
          ),
        );
    return AlertDialog(
      title: Text(_hasPassword ? l.changePassword : l.setPassword),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_hasPassword)
                field(_current, l.currentPassword, (v) => (v ?? '').isEmpty ? l.authErrorGeneric : null,
                    const [AutofillHints.password])
              else ...[
                Text(_codeSent ? l.emailCodeSent : l.setPasswordIntro),
                const SizedBox(height: 12),
                if (!_codeSent)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _sendCode,
                      icon: const Icon(Icons.mark_email_unread_outlined),
                      label: Text(l.sendEmailCode),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextFormField(
                      controller: _current,
                      keyboardType: TextInputType.number,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      decoration: InputDecoration(labelText: l.emailCode),
                      validator: (v) => (v ?? '').trim().isEmpty ? l.wrongEmailCode : null,
                    ),
                  ),
                const SizedBox(height: 12),
              ],
              field(_next, l.newPassword, (v) => (v ?? '').length < 8 ? l.passwordTooShort : null,
                  const [AutofillHints.newPassword]),
              field(_repeat, l.repeatPassword, (v) => v != _next.text ? l.passwordsDontMatch : null,
                  const [AutofillHints.newPassword]),
              if (_error != null)
                Semantics(liveRegion: true, child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          onPressed: _busy || (!_hasPassword && !_codeSent) ? null : _submit,
          child: Text(l.save),
        ),
      ],
    );
  }
}
