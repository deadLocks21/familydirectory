import 'package:familydirectory/core/domain/exceptions/api.exception.dart';
import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/impersonation.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/core/domain/services/admin.repository.dart';
import 'package:familydirectory/core/domain/services/connectivity.service.dart';
import 'package:familydirectory/core/domain/services/links.repository.dart';
import 'package:familydirectory/core/domain/services/persons.repository.dart';

/// La **console de maintenance** : les gestes transverses qui n'ont pas de place
/// dans le parcours d'un membre (doublons, transfert, rôles, liens arbitraires).
///
/// Toutes les autorisations sont vérifiées **côté serveur** ; on se contente ici
/// de refuser l'écriture hors connexion (BRIEF §9.3).
class AdminService {
  final AdminRepository _admin;
  final PersonsRepository _persons;
  final LinksRepository _links;
  final ConnectivityService _connectivity;

  const AdminService(
    this._admin,
    this._persons,
    this._links,
    this._connectivity,
  );

  void _requireOnline() {
    if (!_connectivity.isOnline) throw ApiException.offline();
  }

  Future<List<SelfPerson>> loadPersons({required AdminMode mode}) =>
      _admin.fetchPersons(mode: mode);

  Future<void> merge({
    required String sourceId,
    required String targetId,
    required AdminMode mode,
  }) {
    _requireOnline();
    return _admin.merge(sourceId: sourceId, targetId: targetId, mode: mode);
  }

  Future<SelfPerson> transfer({
    required String personId,
    required String toPersonId,
    required AdminMode mode,
  }) {
    _requireOnline();
    return _admin.transfer(
      personId: personId,
      toPersonId: toPersonId,
      mode: mode,
    );
  }

  Future<SelfPerson> setRole({
    required String personId,
    required Role role,
    required AdminMode mode,
  }) {
    _requireOnline();
    return _admin.setRole(personId: personId, role: role, mode: mode);
  }

  /// Ouvre une observation en lecture seule de la vue de quelqu'un d'autre.
  /// Pas de repli hors ligne : sans réseau il n'y a rien à observer.
  Future<ImpersonationGrant> impersonate(String personId) {
    _requireOnline();
    return _admin.impersonate(personId: personId);
  }

  /// Les cibles observables, groupées par famille. Jamais de cache : cette liste
  /// traverse la frontière entre familles, elle n'a rien à faire sur l'appareil.
  Future<List<CandidateFamily>> loadImpersonationCandidates() {
    _requireOnline();
    return _admin.fetchImpersonationCandidates();
  }

  Future<SelfPerson> createPerson(NewPerson draft, {required AdminMode mode}) {
    _requireOnline();
    return _persons.createPerson(draft, mode: mode);
  }

  Future<void> deletePerson(String id, {required AdminMode mode}) {
    _requireOnline();
    return _persons.deletePerson(id, mode: mode);
  }

  // ── Liens arbitraires ──────────────────────────────────────────────────────
  // Un membre ne pose que des liens directs sur lui-même ; ici on relie
  // n'importe qui à n'importe qui, dans la limite du rôle (borne 3 niveaux
  // pour un admin de branche).

  Future<void> linkParentChild({
    required String parentId,
    required String childId,
    ParentKind kind = ParentKind.biological,
    required AdminMode mode,
  }) {
    _requireOnline();
    return _links.linkParentChild(
      parentId: parentId,
      childId: childId,
      kind: kind,
      mode: mode,
    );
  }

  /// Corrige la nature d'une filiation sans la casser : une adoption reconnue
  /// après coup, une belle-filiation mal saisie.
  Future<void> updateParentChild(
    String id,
    ParentKind kind, {
    required AdminMode mode,
  }) {
    _requireOnline();
    return _links.updateParentChild(id, kind, mode: mode);
  }

  /// Fait évoluer une union depuis la console (mêmes garde-fous que côté membre).
  Future<void> updateUnion(
    String id,
    UnionPatch patch, {
    required AdminMode mode,
  }) {
    _requireOnline();
    return _links.updateUnion(id, patch, mode: mode);
  }

  Future<void> linkUnion({
    required String personAId,
    required String personBId,
    required UnionStatus status,
    required AdminMode mode,
  }) {
    _requireOnline();
    return _links.linkUnion(
      personAId: personAId,
      personBId: personBId,
      status: status,
      mode: mode,
    );
  }

  Future<void> unlinkParentChild(String id, {required AdminMode mode}) {
    _requireOnline();
    return _links.deleteParentChild(id, mode: mode);
  }

  Future<void> unlinkUnion(String id, {required AdminMode mode}) {
    _requireOnline();
    return _links.deleteUnion(id, mode: mode);
  }
}
