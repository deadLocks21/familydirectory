import 'package:family_directory/core/domain/model/enums.dart';
import 'package:family_directory/core/domain/model/links.dart';
import 'package:family_directory/core/domain/services/links.repository.dart';
import 'package:family_directory/infrastructure/in_memory/in_memory_backend.dart';

class InMemoryLinksRepository implements LinksRepository {
  final InMemoryBackend _backend;
  InMemoryLinksRepository([InMemoryBackend? backend])
    : _backend = backend ?? InMemoryBackend.instance;

  @override
  Future<void> linkParentChild({
    required String parentId,
    required String childId,
    required AdminMode mode,
  }) async {
    _backend.addParentChild(ParentChild(parentId: parentId, childId: childId));
  }

  @override
  Future<void> linkUnion({
    required String personAId,
    required String personBId,
    required UnionStatus status,
    required AdminMode mode,
  }) async {
    _backend.linkUnion(personAId, personBId, status);
  }
}
