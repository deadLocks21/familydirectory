import 'package:familydirectory/core/domain/exceptions/api.exception.dart';
import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/household.dart';
import 'package:familydirectory/core/domain/services/connectivity.service.dart';
import 'package:familydirectory/core/domain/services/households.repository.dart';
import 'package:familydirectory/core/domain/services/persons.repository.dart';

/// Création / édition de foyers (écriture en ligne uniquement).
class HouseholdService {
  final HouseholdsRepository _households;
  final PersonsRepository _persons;
  final ConnectivityService _connectivity;

  const HouseholdService(this._households, this._persons, this._connectivity);

  void _requireOnline() {
    if (!_connectivity.isOnline) throw ApiException.offline();
  }

  Future<Household> create(NewHousehold draft, {required AdminMode mode}) {
    _requireOnline();
    return _households.createHousehold(draft, mode: mode);
  }

  Future<Household> update(String id, NewHousehold draft, {required AdminMode mode}) {
    _requireOnline();
    return _households.updateHousehold(id, draft, mode: mode);
  }

  /// Rattache une personne **déjà existante** à un foyer **déjà existant**.
  ///
  /// C'est le déménagement vu depuis le foyer plutôt que depuis la personne : on
  /// ne crée ni fiche ni adresse, on répare un foyer que la saisie a laissé
  /// incomplet (le conjoint saisi avant que l'adresse n'existe, l'enfant rattaché
  /// au mauvais foyer). Une personne n'habite qu'un foyer à la fois (BRIEF §5.3) :
  /// l'ajout ici est donc aussi un départ de son foyer précédent.
  ///
  /// Le droit est vérifié **côté serveur** (mêmes règles que l'édition de fiche,
  /// BRIEF §10.3) : l'app ne fait que proposer les fiches qu'elle sait éditables.
  Future<void> addResident({
    required String personId,
    required String householdId,
    required AdminMode mode,
  }) async {
    _requireOnline();
    await _persons.updatePerson(
      personId,
      PersonPatch(householdId: householdId, householdIdProvided: true),
      mode: mode,
    );
  }
}
