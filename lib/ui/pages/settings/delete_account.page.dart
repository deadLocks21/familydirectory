import 'package:familydirectory/core/application/dtos/session_state.dart';
import 'package:familydirectory/infrastructure/auth/providers/auth.providers.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/resend_code_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Suppression de compte en libre-service (conformité stores Apple/Google).
/// Le compte = le numéro de téléphone (identité de connexion) : on le retire,
/// mais la fiche reste dans l'arbre familial. Confirmé par un code SMS (OTP).
class DeleteAccountPage extends ConsumerStatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  ConsumerState<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends ConsumerState<DeleteAccountPage> {
  final _codeController = TextEditingController();
  bool _codeSent = false;
  bool _loading = false;
  String? _error;
  DateTime? _resendAvailableAt;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _requestCode() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final outcome = await ref
        .read(sessionControllerProvider.notifier)
        .requestAccountDeletionOtp();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = outcome.error;
      // Même refusée pour cause de délai, la demande date le prochain renvoi.
      if (outcome.resendAvailableAt != null) {
        _resendAvailableAt = outcome.resendAvailableAt;
      }
      if (outcome.ok) {
        _codeSent = true;
        _codeController.clear(); // le code précédent vient d'être invalidé
      }
    });
  }

  Future<void> _confirm() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final error = await ref
        .read(sessionControllerProvider.notifier)
        .confirmAccountDeletion(_codeController.text);
    if (!mounted) return;
    // En cas de succès, la session passe à `Anonymous` : le routeur redirige
    // automatiquement vers l'écran d'accueil et démonte cette page.
    if (error == null) return;
    setState(() {
      _loading = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final danger = Theme.of(context).colorScheme.error;
    final session = ref.watch(sessionControllerProvider);
    final phone = switch (session) {
      Authenticated(:final session) ||
      Claiming(:final session) => session.person.phoneNumber,
      _ => null,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Supprimer mon compte')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!_codeSent) ...[
                    Text(
                      phone == null
                          ? 'Un code de confirmation te sera envoyé par SMS.'
                          : 'Un code de confirmation sera envoyé par SMS au $phone.',
                      style: TextStyle(color: colors.textMuted),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _loading ? null : _requestCode,
                      child: _loading
                          ? const _Spinner()
                          : const Text('Recevoir un code par SMS'),
                    ),
                  ] else ...[
                    Text(
                      phone == null
                          ? 'Saisis le code reçu par SMS.'
                          : 'Saisis le code reçu par SMS au $phone.',
                      style: TextStyle(color: colors.textMuted),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _codeController,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 6,
                      autofocus: true,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: const TextStyle(fontSize: 24, letterSpacing: 8),
                      decoration: const InputDecoration(
                        counterText: '',
                        hintText: '••••••',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _loading ? null : _confirm,
                      style: FilledButton.styleFrom(
                        backgroundColor: danger,
                        foregroundColor: Theme.of(context).colorScheme.onError,
                      ),
                      child: _loading
                          ? const _Spinner()
                          : const Text('Supprimer définitivement mon compte'),
                    ),
                    const SizedBox(height: 8),
                    ResendCodeButton(
                      availableAt: _resendAvailableAt,
                      enabled: !_loading,
                      label: 'Renvoyer un code',
                      onResend: _requestCode,
                    ),
                  ],

                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: danger),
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

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 20,
    width: 20,
    child: CircularProgressIndicator(strokeWidth: 2),
  );
}
