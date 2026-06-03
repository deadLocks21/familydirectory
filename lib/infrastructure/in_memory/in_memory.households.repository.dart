import 'package:family_directory/core/domain/model/egocentric_view.dart';
import 'package:family_directory/core/domain/model/enums.dart';
import 'package:family_directory/core/domain/model/household.dart';
import 'package:family_directory/core/domain/services/households.repository.dart';
import 'package:family_directory/infrastructure/in_memory/in_memory_backend.dart';

class InMemoryHouseholdsRepository implements HouseholdsRepository {
  final InMemoryBackend _backend;
  InMemoryHouseholdsRepository([InMemoryBackend? backend])
    : _backend = backend ?? InMemoryBackend.instance;

  @override
  Future<Household> createHousehold(NewHousehold draft, {required AdminMode mode}) async =>
      _backend.createHousehold(draft);

  @override
  Future<Household> updateHousehold(String id, NewHousehold draft, {required AdminMode mode}) async =>
      _backend.updateHousehold(id, draft);
}
