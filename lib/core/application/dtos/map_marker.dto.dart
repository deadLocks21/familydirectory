import 'package:family_directory/core/application/dtos/person.dto.dart';

/// Un marqueur = un foyer visible (regroupe ses habitants vivants).
class MapMarkerDto {
  final String householdId;
  final String city;
  final double latitude;
  final double longitude;
  final bool isApproximate; // tier B : épinglé au centre-ville
  final List<PersonDto> residents;

  const MapMarkerDto({
    required this.householdId,
    required this.city,
    required this.latitude,
    required this.longitude,
    required this.isApproximate,
    required this.residents,
  });

  String get label => residents.length == 1
      ? residents.first.fullName
      : '${residents.length} habitants · $city';
}
