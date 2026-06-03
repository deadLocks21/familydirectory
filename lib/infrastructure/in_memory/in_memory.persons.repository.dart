import 'package:family_directory/core/domain/model/egocentric_view.dart';
import 'package:family_directory/core/domain/model/enums.dart';
import 'package:family_directory/core/domain/model/self_person.dart';
import 'package:family_directory/core/domain/services/persons.repository.dart';
import 'package:family_directory/infrastructure/in_memory/in_memory_backend.dart';

class InMemoryPersonsRepository implements PersonsRepository {
  final InMemoryBackend _backend;
  InMemoryPersonsRepository([InMemoryBackend? backend])
    : _backend = backend ?? InMemoryBackend.instance;

  @override
  Future<EgocentricView> fetchView({required AdminMode mode}) async => _backend.view;

  @override
  Future<SelfPerson> fetchMe() async => _backend.me;

  @override
  Future<SelfPerson> createPerson(NewPerson draft, {required AdminMode mode}) async =>
      _backend.createPerson(draft);

  @override
  Future<SelfPerson> updatePerson(String id, PersonPatch patch, {required AdminMode mode}) async =>
      _backend.updatePerson(id, patch);

  @override
  Future<void> deletePerson(String id, {required AdminMode mode}) async =>
      _backend.deletePerson(id);
}
