import 'package:familydirectory/core/application/dtos/person.dto.dart';
import 'package:familydirectory/core/domain/model/enums.dart';

/// Nœud d'arbre ego-centré. Inclut les défunts (✝). `generation` est relative à
/// l'ego (négatif = ascendants, 0 = ego/fratrie, positif = descendants).
class TreeNodeDto {
  final PersonDto person;
  final int generation;
  final List<String> parentIds;
  final List<String> partnerIds;

  /// Statut de l'union avec chaque partenaire (pour styliser le trait de couple :
  /// plein pour une union courante, atténué/pointillé pour divorcé·e/séparé·e).
  final Map<String, UnionStatus> partnerStatus;

  const TreeNodeDto({
    required this.person,
    required this.generation,
    required this.parentIds,
    required this.partnerIds,
    this.partnerStatus = const {},
  });
}
