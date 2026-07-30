import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/enums.dart';

/// Pose, évolution et suppression des liens atomiques (filiation + union).
abstract interface class LinksRepository {
  Future<void> linkParentChild({
    required String parentId,
    required String childId,
    ParentKind kind = ParentKind.biological,
    required AdminMode mode,
  });

  /// Corrige la **nature** d'une filiation. Les extrémités ne bougent pas :
  /// rattacher à un autre parent, c'est un autre lien.
  Future<void> updateParentChild(
    String id,
    ParentKind kind, {
    required AdminMode mode,
  });
  Future<void> linkUnion({
    required String personAId,
    required String personBId,
    required UnionStatus status,
    required AdminMode mode,
  });

  /// Fait évoluer un couple **sans casser le lien** (marié → séparé → divorcé) :
  /// l'union garde son identité et sa date de début.
  Future<void> updateUnion(
    String id,
    UnionPatch patch, {
    required AdminMode mode,
  });

  Future<void> deleteParentChild(String id, {required AdminMode mode});
  Future<void> deleteUnion(String id, {required AdminMode mode});
}
