import 'package:familydirectory/core/domain/exceptions/api.exception.dart';
import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/household.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/core/domain/services/connectivity.service.dart';
import 'package:familydirectory/core/domain/services/households.repository.dart';
import 'package:familydirectory/core/domain/services/links.repository.dart';
import 'package:familydirectory/core/domain/services/persons.repository.dart';

/// Les **gestes de la vie courante** (BRIEF §6.2, §6.3, §10.3).
///
/// Un membre ne manipule jamais le graphe directement : il déclare ce qui lui
/// arrive — une naissance, un déménagement, une séparation — et le service le
/// traduit en appels d'écriture. Les droits sont vérifiés **côté serveur** ;
/// ici on ne fait que composer et refuser l'écriture hors connexion (§9.3).
class LifeEventService {
  final PersonsRepository _persons;
  final HouseholdsRepository _households;
  final LinksRepository _links;
  final ConnectivityService _connectivity;

  const LifeEventService(this._persons, this._households, this._links, this._connectivity);

  void _requireOnline() {
    if (!_connectivity.isOnline) throw ApiException.offline();
  }

  // ── Foyer ──────────────────────────────────────────────────────────────────

  /// « On déménage » : le foyer partagé change d'adresse — tous ses habitants
  /// suivent. C'est le geste courant d'une famille qui bouge ensemble.
  Future<Household> moveHousehold(
    String householdId,
    NewHousehold draft, {
    required AdminMode mode,
  }) {
    _requireOnline();
    return _households.updateHousehold(householdId, draft, mode: mode);
  }

  /// « Prendre son propre logement » : un **nouveau** foyer, dont la personne
  /// devient le seul habitant. À distinguer du déménagement collectif — c'est ce
  /// qui sépare une famille qui bouge d'un enfant qui part.
  Future<Household> moveToOwnHousehold(
    String personId,
    NewHousehold draft, {
    required AdminMode mode,
  }) {
    _requireOnline();
    // Le serveur crée le foyer et rattache la personne dans la même transaction.
    return _households.createHousehold(
      NewHousehold(
        label: draft.label,
        addressLine1: draft.addressLine1,
        addressLine2: draft.addressLine2,
        postalCode: draft.postalCode,
        city: draft.city,
        country: draft.country,
        latitude: draft.latitude,
        longitude: draft.longitude,
        assignPersonId: personId,
      ),
      mode: mode,
    );
  }

  // ── Naissance ──────────────────────────────────────────────────────────────

  /// « Un enfant est né » : la fiche et ses **deux** filiations sont posées en un
  /// seul appel (transaction serveur). `coParentId` doit être le/la conjoint·e
  /// du parent déclarant tant qu'il n'est pas admin.
  Future<SelfPerson> recordBirth({
    required String parentId,
    String? coParentId,
    required String firstName,
    required String lastName,
    DateTime? birthDate,
    Gender? gender,
    String? householdId,
    required AdminMode mode,
  }) {
    _requireOnline();
    return _persons.createPerson(
      NewPerson(
        firstName: firstName,
        lastName: lastName,
        gender: gender,
        birthDate: birthDate,
        householdId: householdId,
        link: PersonLinkDraft(anchorId: parentId, type: LinkType.child),
        coParent: coParentId == null ? null : CoParentDraft(personId: coParentId),
      ),
      mode: mode,
    );
  }

  // ── Couple ─────────────────────────────────────────────────────────────────

  /// « Je me mets en couple » avec quelqu'un qui n'est pas encore dans la tribu.
  Future<SelfPerson> addPartner({
    required String anchorId,
    required String firstName,
    required String lastName,
    required UnionStatus status,
    DateTime? birthDate,
    Gender? gender,
    String? phoneNumber,
    required AdminMode mode,
  }) {
    _requireOnline();
    return _persons.createPerson(
      NewPerson(
        firstName: firstName,
        lastName: lastName,
        gender: gender,
        birthDate: birthDate,
        phoneNumber: phoneNumber,
        link: PersonLinkDraft(anchorId: anchorId, type: LinkType.spouse, unionStatus: status),
      ),
      mode: mode,
    );
  }

  /// « Mon couple évolue » : mariage, séparation, divorce. On **fait évoluer**
  /// l'union existante plutôt que de la casser — sans quoi on perdrait sa date
  /// de début et l'identité du lien.
  Future<void> updateUnion(
    String unionId, {
    required UnionStatus status,
    DateTime? endedOn,
    required AdminMode mode,
  }) {
    _requireOnline();
    // Une union qui se termine porte sa date de fin ; une union qui reprend
    // (réconciliation) doit l'effacer, d'où le `provided` explicite.
    final ends = status == UnionStatus.separated ||
        status == UnionStatus.divorced ||
        status == UnionStatus.widowed;
    return _links.updateUnion(
      unionId,
      UnionPatch(status: status, endedOn: ends ? endedOn : null, endedOnProvided: true),
      mode: mode,
    );
  }

  // ── Fiche ──────────────────────────────────────────────────────────────────

  /// « Déclarer un décès ». Sur une fiche **réclamée**, le serveur refusera à un
  /// membre : c'est un garde-fou assumé, le geste passe alors par un admin.
  Future<SelfPerson> recordDeath(
    String personId,
    DateTime date, {
    required AdminMode mode,
  }) {
    _requireOnline();
    return _persons.updatePerson(
      personId,
      PersonPatch(deathDate: date, deathDateProvided: true),
      mode: mode,
    );
  }

  /// Coordonnées : téléphone (qui rend la fiche réclamable par son titulaire).
  Future<SelfPerson> updateContact(
    String personId, {
    String? phoneNumber,
    required AdminMode mode,
  }) {
    _requireOnline();
    return _persons.updatePerson(
      personId,
      PersonPatch(phoneNumber: phoneNumber, phoneNumberProvided: true),
      mode: mode,
    );
  }
}
