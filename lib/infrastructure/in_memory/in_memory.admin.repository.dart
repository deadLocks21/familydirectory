import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/core/domain/services/admin.repository.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory_backend.dart';

class InMemoryAdminRepository implements AdminRepository {
  final InMemoryBackend _backend;
  InMemoryAdminRepository([InMemoryBackend? backend])
    : _backend = backend ?? InMemoryBackend.instance;

  @override
  Future<List<SelfPerson>> fetchPersons({required AdminMode mode}) async =>
      _backend.administrablePersons();

  @override
  Future<void> merge({
    required String sourceId,
    required String targetId,
    required AdminMode mode,
  }) async => _backend.merge(sourceId, targetId);

  @override
  Future<SelfPerson> transfer({
    required String personId,
    required String toPersonId,
    required AdminMode mode,
  }) async => _backend.selfOf(personId);

  @override
  Future<SelfPerson> setRole({
    required String personId,
    required Role role,
    required AdminMode mode,
  }) async => _backend.setRole(personId, role);
}
