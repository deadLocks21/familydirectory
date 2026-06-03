import 'package:family_directory/core/domain/model/egocentric_view.dart';
import 'package:family_directory/core/domain/model/enums.dart';
import 'package:family_directory/core/domain/services/connectivity.service.dart';
import 'package:family_directory/core/domain/services/links.repository.dart';
import 'package:family_directory/core/domain/services/persons.repository.dart';
import 'package:family_directory/core/domain/exceptions/api.exception.dart';

/// Création / édition de personnes + pose de liens (écriture EN LIGNE uniquement,
/// BRIEF §9.3 : hors-ligne, l'écriture est verrouillée).
class PersonEditService {
  final PersonsRepository _persons;
  final LinksRepository _links;
  final ConnectivityService _connectivity;

  const PersonEditService(this._persons, this._links, this._connectivity);

  void _requireOnline() {
    if (!_connectivity.isOnline) throw ApiException.offline();
  }

  Future<void> createPerson(NewPerson draft, {required AdminMode mode}) async {
    _requireOnline();
    await _persons.createPerson(draft, mode: mode);
  }

  Future<void> updatePerson(String id, PersonPatch patch, {required AdminMode mode}) async {
    _requireOnline();
    await _persons.updatePerson(id, patch, mode: mode);
  }

  Future<void> deletePerson(String id, {required AdminMode mode}) async {
    _requireOnline();
    await _persons.deletePerson(id, mode: mode);
  }

  Future<void> markDeceased(String id, DateTime date, {required AdminMode mode}) async {
    _requireOnline();
    await _persons.updatePerson(
      id,
      PersonPatch(deathDate: date, deathDateProvided: true),
      mode: mode,
    );
  }

  Future<void> linkUnion(
    String anchorId,
    String partnerId,
    UnionStatus status, {
    required AdminMode mode,
  }) async {
    _requireOnline();
    await _links.linkUnion(
      personAId: anchorId,
      personBId: partnerId,
      status: status,
      mode: mode,
    );
  }
}
