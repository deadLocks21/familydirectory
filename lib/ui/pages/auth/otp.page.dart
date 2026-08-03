import 'package:familydirectory/core/application/dtos/session_state.dart';
import 'package:familydirectory/infrastructure/auth/providers/auth.providers.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/resend_code_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class OtpPage extends ConsumerStatefulWidget {
  const OtpPage({super.key});

  @override
  ConsumerState<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends ConsumerState<OtpPage> {
  final _controller = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final error = await ref
        .read(sessionControllerProvider.notifier)
        .verifyOtp(_controller.text);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = error;
    });
  }

  /// Redemande un code. Le champ est vidé : le code qu'on y avait tapé vient
  /// d'être invalidé par le nouvel envoi, autant ne pas laisser croire l'inverse.
  Future<void> _resend() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final error = await ref.read(sessionControllerProvider.notifier).resendOtp();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = error;
      if (error == null) _controller.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final state = ref.watch(sessionControllerProvider);
    final requested = state is OtpRequested ? state : null;
    final phone = requested?.phone.e164 ?? '';
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            // Bouton retour en superposition : pas de hauteur d'appbar réservée,
            // le contenu reste centré dans l'écran.
            Align(
              alignment: Alignment.topLeft,
              child: BackButton(
                onPressed: () =>
                    ref.read(sessionControllerProvider.notifier).backToPhone(),
              ),
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Entre ton code',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Code envoyé par SMS au $phone',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: colors.textMuted),
                      ),
                      const SizedBox(height: 28),
                      TextField(
                        controller: _controller,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        maxLength: 6,
                        style: const TextStyle(fontSize: 24, letterSpacing: 8),
                        decoration: const InputDecoration(
                          counterText: '',
                          hintText: '••••••',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: TextStyle(color: colors.terracotta),
                        ),
                      ],
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _loading ? null : _submit,
                          child: _loading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Se connecter'),
                        ),
                      ),
                      const SizedBox(height: 4),
                      ResendCodeButton(
                        availableAt: requested?.resendAvailableAt,
                        enabled: !_loading,
                        onResend: _resend,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
