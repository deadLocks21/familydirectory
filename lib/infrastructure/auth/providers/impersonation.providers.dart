import 'package:familydirectory/core/domain/model/session.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'impersonation.providers.g.dart';

/// L'observation en cours : la session **empruntée**, ou `null` (BRIEF §10.4).
///
/// Volontairement réduit à un porteur d'état, sans aucune dépendance sur un
/// service : c'est ce qui permet à `currentSession` de le consulter sans créer
/// de cycle avec la couche réseau. L'orchestration (appel API, invalidation des
/// caches) vit dans `ui/pages/admin/impersonation_actions.dart`.
///
/// **Jamais persisté.** Une observation qui survivrait au redémarrage de l'app
/// serait le piège classique : on rouvre Ma Tribu le lendemain en croyant être
/// soi-même. Elle meurt avec le processus, et de toute façon avec le jeton.
@Riverpod(keepAlive: true)
class Impersonation extends _$Impersonation {
  @override
  Session? build() => null;

  void begin(Session session) => state = session;

  void end() => state = null;
}
