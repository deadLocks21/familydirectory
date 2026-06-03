import 'package:family_directory/core/domain/model/egocentric_view.dart';
import 'package:family_directory/core/domain/model/enums.dart';
import 'package:family_directory/core/domain/model/household.dart';

/// Création / édition de foyers (géocodage côté serveur).
abstract interface class HouseholdsRepository {
  Future<Household> createHousehold(NewHousehold draft, {required AdminMode mode});
  Future<Household> updateHousehold(
    String id,
    NewHousehold draft, {
    required AdminMode mode,
  });
}
