import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/impersonation.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';

/// Opérations de maintenance réservées aux `admin` / `super_admin` (BRIEF §10.3).
///
/// Ce sont les gestes qui n'ont **pas de contexte naturel** dans l'app — on ne
/// « fusionne pas un doublon » depuis une fiche. D'où un dépôt à part, servant
/// l'écran Administration et lui seul.
abstract interface class AdminRepository {
  /// Liste à plat des fiches administrables (tout pour le super admin en mode
  /// super, le voisinage pour un admin de branche).
  Future<List<SelfPerson>> fetchPersons({required AdminMode mode});

  /// Fusionne le doublon `sourceId` dans `targetId` : les liens sont repointés,
  /// la source est soft-supprimée.
  Future<void> merge({
    required String sourceId,
    required String targetId,
    required AdminMode mode,
  });

  /// Transfère la propriété (`created_by`) d'une fiche.
  Future<SelfPerson> transfer({
    required String personId,
    required String toPersonId,
    required AdminMode mode,
  });

  /// Promotion / rétrogradation. Réservé au super admin, et jamais sur soi-même.
  Future<SelfPerson> setRole({
    required String personId,
    required Role role,
    required AdminMode mode,
  });

  /// Ouvre une **observation** en lecture seule de la vue d'une autre personne
  /// (BRIEF §10.4). Réservé au super admin ; jamais sur soi-même ni sur un pair.
  Future<ImpersonationGrant> impersonate({required String personId});

  /// Les cibles observables, groupées par famille (BRIEF §10.4).
  ///
  /// Route à part de `fetchPersons`, qui est bornée au tenant par construction :
  /// c'est ici, et ici seulement, que l'app voit au-delà de sa propre famille.
  /// Réservé au super admin portant le droit sans borne — sinon **403**.
  Future<List<CandidateFamily>> fetchImpersonationCandidates();
}
