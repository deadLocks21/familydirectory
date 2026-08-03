import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/ui/pages/admin/impersonation_actions.dart';
import 'package:familydirectory/ui/router/app_router.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/tribu_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Choix d'un **pair** super admin à observer (BRIEF §10.4).
///
/// Sa place est dans les réglages, et non dans la console d'administration comme
/// « Voir l'app comme … » : ce n'est pas un geste de maintenance sur une fiche
/// mais un outil de mise au point, ouvert par un build particulier et par un
/// droit posé en base. L'appeler suppose que les deux verrous sont déjà tombés —
/// la feuille ne les vérifie pas, elle n'est pas atteignable autrement.
Future<void> showSuperAdminImpersonationSheet(BuildContext context, WidgetRef ref) {
  return TribuSheet.show<void>(
    context,
    title: 'Observer un autre super admin',
    subtitle: 'Sa vue, en lecture seule, pendant 15 min',
    builder: (_) => const [_PeerList()],
  );
}

class _PeerList extends ConsumerWidget {
  const _PeerList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final peers = ref.watch(superAdminPeersProvider);

    return peers.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text('$error', style: TextStyle(color: colors.terracotta)),
      ),
      data: (list) => list.isEmpty
          // Le cas ordinaire d'une tribu : un seul super admin, donc personne à
          // observer. Le dire vaut mieux qu'une feuille vide, qui se lirait
          // comme un chargement qui n'a pas abouti.
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Tu es le seul super admin de la famille.',
                style: TextStyle(color: colors.textMuted),
              ),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final peer in list) _PeerTile(peer: peer),
              ],
            ),
    );
  }
}

class _PeerTile extends ConsumerWidget {
  final SelfPerson peer;
  const _PeerTile({required this.peer});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: colors.accentSoft,
        child: Icon(Icons.visibility_outlined, color: colors.accent, size: 20),
      ),
      title: Text(peer.fullName),
      subtitle: Text(
        peer.claimed ? 'Super admin · fiche réclamée' : 'Super admin · non réclamée',
        style: TextStyle(color: colors.textMuted, fontSize: 12),
      ),
      onTap: () async {
        final messenger = ScaffoldMessenger.of(context);
        final navigator = Navigator.of(context);
        final router = GoRouter.of(context);
        final error = await startImpersonation(ref, peer);
        if (error != null) {
          messenger.showSnackBar(SnackBar(content: Text(error)));
          return;
        }
        navigator.pop(); // ferme la feuille
        // Retour à l'annuaire : c'est sa vue qu'on est venu regarder, pas les
        // réglages — qui montreraient désormais les siens.
        router.go(AppRoutes.directory);
      },
    );
  }
}
