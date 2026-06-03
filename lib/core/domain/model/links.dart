import 'package:family_directory/core/domain/model/enums.dart';

/// Lien atomique de filiation parent → enfant.
class ParentChild {
  final String parentId;
  final String childId;
  final String kind;
  const ParentChild({required this.parentId, required this.childId, this.kind = 'biological'});

  factory ParentChild.fromJson(Map<String, dynamic> json) => ParentChild(
    parentId: json['parent_id'] as String,
    childId: json['child_id'] as String,
    kind: json['kind'] as String? ?? 'biological',
  );

  Map<String, dynamic> toJson() => {'parent_id': parentId, 'child_id': childId, 'kind': kind};
}

/// Lien atomique de couple (ordre canonique a < b).
class FamilyUnion {
  final String personAId;
  final String personBId;
  final UnionStatus status;
  final DateTime? startedOn;
  final DateTime? endedOn;

  const FamilyUnion({
    required this.personAId,
    required this.personBId,
    required this.status,
    this.startedOn,
    this.endedOn,
  });

  factory FamilyUnion.fromJson(Map<String, dynamic> json) => FamilyUnion(
    personAId: json['person_a_id'] as String,
    personBId: json['person_b_id'] as String,
    status: UnionStatus.fromWire(json['status'] as String?),
    startedOn: _date(json['started_on'] as String?),
    endedOn: _date(json['ended_on'] as String?),
  );

  Map<String, dynamic> toJson() => {
    'person_a_id': personAId,
    'person_b_id': personBId,
    'status': status.wire,
    'started_on': _dateStr(startedOn),
    'ended_on': _dateStr(endedOn),
  };

  static DateTime? _date(String? value) => value == null ? null : DateTime.tryParse(value);
  static String? _dateStr(DateTime? value) =>
      value?.toIso8601String().substring(0, 10);
}
