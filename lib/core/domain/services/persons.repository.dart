import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';

/// Accès à la vue égocentrée + écriture des personnes (BRIEF §5.1, §8.5).
abstract interface class PersonsRepository {
  Future<EgocentricView> fetchView({required AdminMode mode});
  Future<SelfPerson> fetchMe();
  Future<SelfPerson> updatePerson(String id, PersonPatch patch, {required AdminMode mode});

  /// Crée une fiche **et son rattachement au graphe** en un seul appel : côté
  /// serveur, personne et liens sont posés dans la même transaction.
  Future<SelfPerson> createPerson(NewPerson draft, {required AdminMode mode});

  /// Soft-delete (admin borné / super admin).
  Future<void> deletePerson(String id, {required AdminMode mode});
}
