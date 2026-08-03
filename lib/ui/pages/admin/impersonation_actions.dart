import 'package:familydirectory/core/domain/exceptions/api.exception.dart';
import 'package:familydirectory/core/domain/model/session.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/auth/providers/auth.providers.dart';
import 'package:familydirectory/infrastructure/auth/providers/impersonation.providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Entrée et sortie d'observation (BRIEF §10.4).
///
/// Ces fonctions vivent dans la couche UI, et non à côté du porteur d'état :
/// elles ont besoin du service admin, qui dépend lui-même de la session — le
/// porteur d'état doit rester sans dépendance pour que `currentSession` puisse
/// le consulter.

/// Ouvre l'observation de `personId`. Renvoie un message d'erreur, ou null.
///
/// Un identifiant suffit : c'est le serveur qui renvoie la fiche observée, et
/// les cibles hors famille ne sont de toute façon connues que par leur nom
/// (cf. `ImpersonationCandidate`).
Future<String?> startImpersonation(WidgetRef ref, String personId) async {
  final real = ref.read(realSessionProvider);
  if (real == null) return 'Session expirée. Reconnecte-toi.';

  try {
    final grant = await ref.read(adminServiceProvider).impersonate(personId);
    // Le device reste celui du super admin : c'est lui qui porte la session
    // côté serveur, et sa suppression (déconnexion) coupe l'observation.
    ref
        .read(impersonationProvider.notifier)
        .begin(Session(jwt: grant.jwt, device: real.device, person: grant.person));
    return null;
  } on ApiException catch (e) {
    return e.message;
  }
}

/// Rend la main au super admin. Idempotent.
void stopImpersonation(WidgetRef ref) => ref.read(impersonationProvider.notifier).end();
