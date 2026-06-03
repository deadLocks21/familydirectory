import 'package:family_directory/core/application/dtos/session_state.dart';
import 'package:family_directory/infrastructure/auth/providers/auth.providers.dart';
import 'package:family_directory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Réclamation de fiche à la 1re connexion (BRIEF §6.7) : « Tu es bien X ? ».
class ClaimPage extends ConsumerStatefulWidget {
  const ClaimPage({super.key});

  @override
  ConsumerState<ClaimPage> createState() => _ClaimPageState();
}

class _ClaimPageState extends ConsumerState<ClaimPage> {
  bool _loading = false;

  Future<void> _confirm() async {
    setState(() => _loading = true);
    await ref.read(sessionControllerProvider.notifier).confirmClaim();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final state = ref.watch(sessionControllerProvider);
    final name = state is Claiming ? state.candidate.fullName : '';
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.waving_hand_outlined, size: 56, color: colors.accent),
                const SizedBox(height: 20),
                Text('Bienvenue !', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 12),
                Text(
                  'Tu es bien $name ?',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.textMuted, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  'En confirmant, tu deviens maître de ta fiche.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.textMuted, fontSize: 13),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _loading ? null : _confirm,
                    child: _loading
                        ? const SizedBox(
                            height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text('Oui, c’est moi'),
                  ),
                ),
                TextButton(
                  onPressed: () => ref.read(sessionControllerProvider.notifier).logout(),
                  child: const Text('Ce n’est pas moi'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
