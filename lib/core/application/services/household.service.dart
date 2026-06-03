import 'package:family_directory/core/domain/exceptions/api.exception.dart';
import 'package:family_directory/core/domain/model/egocentric_view.dart';
import 'package:family_directory/core/domain/model/enums.dart';
import 'package:family_directory/core/domain/model/household.dart';
import 'package:family_directory/core/domain/services/connectivity.service.dart';
import 'package:family_directory/core/domain/services/households.repository.dart';

/// Création / édition de foyers (écriture en ligne uniquement).
class HouseholdService {
  final HouseholdsRepository _households;
  final ConnectivityService _connectivity;

  const HouseholdService(this._households, this._connectivity);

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
}
