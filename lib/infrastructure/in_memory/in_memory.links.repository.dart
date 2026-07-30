import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/links.dart';
import 'package:familydirectory/core/domain/services/links.repository.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory_backend.dart';
import 'package:uuid/uuid.dart';

class InMemoryLinksRepository implements LinksRepository {
  final InMemoryBackend _backend;
  InMemoryLinksRepository([InMemoryBackend? backend])
    : _backend = backend ?? InMemoryBackend.instance;

  @override
  Future<void> linkParentChild({
    required String parentId,
    required String childId,
    ParentKind kind = ParentKind.biological,
    required AdminMode mode,
  }) async {
    _backend.addParentChild(
      ParentChild(
        id: const Uuid().v4(),
        parentId: parentId,
        childId: childId,
        kind: kind,
      ),
    );
  }

  @override
  Future<void> updateParentChild(
    String id,
    ParentKind kind, {
    required AdminMode mode,
  }) async => _backend.updateParentChild(id, kind);

  @override
  Future<void> linkUnion({
    required String personAId,
    required String personBId,
    required UnionStatus status,
    required AdminMode mode,
  }) async {
    _backend.linkUnion(personAId, personBId, status);
  }

  @override
  Future<void> updateUnion(
    String id,
    UnionPatch patch, {
    required AdminMode mode,
  }) async => _backend.updateUnion(id, patch);

  @override
  Future<void> deleteParentChild(String id, {required AdminMode mode}) async =>
      _backend.deleteParentChild(id);

  @override
  Future<void> deleteUnion(String id, {required AdminMode mode}) async =>
      _backend.deleteUnion(id);
}
