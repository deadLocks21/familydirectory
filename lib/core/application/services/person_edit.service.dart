import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/services/connectivity.service.dart';
import 'package:familydirectory/core/domain/services/persons.repository.dart';
import 'package:familydirectory/core/domain/exceptions/api.exception.dart';

/// Édition de fiches (adresse, état civil…). Écriture EN LIGNE uniquement
/// (BRIEF §9.3 : hors-ligne, l'écriture est verrouillée). L'ajout et la
/// suppression de membres sont réservés aux admins (hors app mobile).
class PersonEditService {
  final PersonsRepository _persons;
  final ConnectivityService _connectivity;

  const PersonEditService(this._persons, this._connectivity);

  Future<void> updatePerson(String id, PersonPatch patch, {required AdminMode mode}) async {
    if (!_connectivity.isOnline) throw ApiException.offline();
    await _persons.updatePerson(id, patch, mode: mode);
  }
}
