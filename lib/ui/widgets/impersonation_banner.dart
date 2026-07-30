import 'package:familydirectory/infrastructure/auth/providers/impersonation.providers.dart';
import 'package:familydirectory/ui/pages/admin/impersonation_actions.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bandeau d'observation (BRIEF §10.4), posé au-dessus de **tous** les écrans.
///
/// Délibérément voyant et non masquable, contrairement au rappel du mode admin :
/// se croire soi-même alors qu'on regarde la vue d'un autre est la seule erreur
/// vraiment coûteuse de ce dispositif. Il porte aussi la sortie, pour qu'elle
/// soit toujours à un geste.
class ImpersonationBanner extends ConsumerWidget {
  const ImpersonationBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(impersonationProvider);
    if (session == null) return const SizedBox.shrink();

    final colors = context.appColors;
    return Material(
      color: colors.terracotta,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
          child: Row(
            children: [
              const Icon(Icons.visibility_outlined, size: 16, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tu vois l’app comme ${session.person.fullName} — lecture seule',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => stopImpersonation(ref),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('Quitter'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
