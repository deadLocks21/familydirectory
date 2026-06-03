import 'package:family_directory/core/application/dtos/person.dto.dart';

/// Nœud d'arbre ego-centré. Inclut les défunts (✝). `generation` est relative à
/// l'ego (négatif = ascendants, 0 = ego/fratrie, positif = descendants).
class TreeNodeDto {
  final PersonDto person;
  final int generation;
  final List<String> parentIds;
  final List<String> partnerIds;

  const TreeNodeDto({
    required this.person,
    required this.generation,
    required this.parentIds,
    required this.partnerIds,
  });
}
