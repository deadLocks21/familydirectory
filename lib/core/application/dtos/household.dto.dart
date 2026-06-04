import 'package:familydirectory/core/application/dtos/person.dto.dart';

/// Un foyer pour la vue Annuaire : identité + adresse + ses habitants vivants.
class HouseholdDto {
  final String id;
  final String? label;
  final String city;
  final String? region;
  final String oneLineAddress;
  final bool hasExactAddress;
  final List<PersonDto> residents;

  const HouseholdDto({
    required this.id,
    required this.label,
    required this.city,
    required this.region,
    required this.oneLineAddress,
    required this.hasExactAddress,
    required this.residents,
  });

  /// Nom affiché : le libellé du foyer s'il existe, sinon « Famille » + le nom.
  String get displayName {
    if (label != null && label!.trim().isNotEmpty) return label!.trim();
    return residents.isEmpty ? city : 'Famille ${residents.first.lastName}';
  }

  String get residentsSummary =>
      '${residents.length} habitant${residents.length > 1 ? 's' : ''}';
}
