import 'package:familydirectory/core/domain/model/enums.dart';

/// Lien atomique de filiation parent → enfant.
///
/// L'`id` est celui de la ligne côté serveur : c'est lui qui permet de détacher
/// le lien depuis l'écran d'administration.
class ParentChild {
  final String id;
  final String parentId;
  final String childId;
  final ParentKind kind;
  const ParentChild({
    required this.id,
    required this.parentId,
    required this.childId,
    this.kind = ParentKind.biological,
  });

  factory ParentChild.fromJson(Map<String, dynamic> json) => ParentChild(
    id: json['id'] as String? ?? '',
    parentId: json['parent_id'] as String,
    childId: json['child_id'] as String,
    kind: ParentKind.fromWire(json['kind'] as String?),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'parent_id': parentId,
    'child_id': childId,
    'kind': kind.wire,
  };
}

/// Lien atomique de couple (ordre canonique a < b).
///
/// L'`id` porte l'identité du couple dans le temps : c'est lui qu'on fait
/// évoluer (marié → séparé → divorcé) plutôt que de casser puis reposer le lien.
class FamilyUnion {
  final String id;
  final String personAId;
  final String personBId;
  final UnionStatus status;
  final DateTime? startedOn;
  final DateTime? endedOn;

  const FamilyUnion({
    required this.id,
    required this.personAId,
    required this.personBId,
    required this.status,
    this.startedOn,
    this.endedOn,
  });

  /// L'autre extrémité du couple, vue depuis `personId`.
  String? partnerOf(String personId) {
    if (personId == personAId) return personBId;
    if (personId == personBId) return personAId;
    return null;
  }

  factory FamilyUnion.fromJson(Map<String, dynamic> json) => FamilyUnion(
    id: json['id'] as String? ?? '',
    personAId: json['person_a_id'] as String,
    personBId: json['person_b_id'] as String,
    status: UnionStatus.fromWire(json['status'] as String?),
    startedOn: _date(json['started_on'] as String?),
    endedOn: _date(json['ended_on'] as String?),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'person_a_id': personAId,
    'person_b_id': personBId,
    'status': status.wire,
    'started_on': _dateStr(startedOn),
    'ended_on': _dateStr(endedOn),
  };

  static DateTime? _date(String? value) =>
      value == null ? null : DateTime.tryParse(value);
  static String? _dateStr(DateTime? value) =>
      value?.toIso8601String().substring(0, 10);
}
