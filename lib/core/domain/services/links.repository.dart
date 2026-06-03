import 'package:family_directory/core/domain/model/enums.dart';

/// Pose et suppression des liens atomiques (filiation + union).
abstract interface class LinksRepository {
  Future<void> linkParentChild({
    required String parentId,
    required String childId,
    required AdminMode mode,
  });
  Future<void> linkUnion({
    required String personAId,
    required String personBId,
    required UnionStatus status,
    required AdminMode mode,
  });
}
