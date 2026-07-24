import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/household.dart';
import 'package:familydirectory/core/domain/model/person.dart';

/// Ce que l'UI affiche d'une personne (jamais l'entité Domain directement).
class PersonDto {
  final String id;
  final String fullName;
  final String firstName;
  final String lastName;
  final String? maidenName;
  final Gender gender;
  final DateTime? birthDate;
  final String? city; // tier B : ville seule
  final String? exactAddress; // tier A uniquement
  final String? phoneNumber; // tier A uniquement
  final String relationLabel;
  final LinkCategory category;
  final VisibilityTier tier;
  final bool isSelf;
  final bool isDeceased;
  final int? deathYear;
  final bool canEdit;
  final String? householdId;
  final String? photoUrl;

  const PersonDto({
    required this.id,
    required this.fullName,
    required this.firstName,
    required this.lastName,
    required this.gender,
    required this.relationLabel,
    required this.category,
    required this.tier,
    required this.isSelf,
    required this.isDeceased,
    required this.canEdit,
    this.maidenName,
    this.birthDate,
    this.city,
    this.exactAddress,
    this.phoneNumber,
    this.deathYear,
    this.householdId,
    this.photoUrl,
  });

  String get initials {
    final f = firstName.isNotEmpty ? firstName[0] : '';
    final l = lastName.isNotEmpty ? lastName[0] : '';
    return (f + l).toUpperCase();
  }

  /// Dates de vie d'un défunt, en clair et sans symbole ; `null` si on n'a
  /// aucune année. Volontairement sobre : pas de croix, pas d'âge au décès
  /// (brutal quand la personne est partie jeune) — juste les années.
  String? get lifeSpan {
    if (deathYear == null) return null;
    final birth = birthDate?.year;
    return birth != null ? '$birth – $deathYear' : 'jusqu’en $deathYear';
  }

  int? get age {
    if (birthDate == null) return null;
    final now = DateTime.now();
    var years = now.year - birthDate!.year;
    if (now.month < birthDate!.month ||
        (now.month == birthDate!.month && now.day < birthDate!.day)) {
      years--;
    }
    return years;
  }

  factory PersonDto.fromDomain(Person p, Household? household) {
    return PersonDto(
      id: p.id,
      fullName: p.fullName,
      firstName: p.firstName,
      lastName: p.lastName,
      maidenName: p.maidenName,
      gender: p.gender,
      birthDate: p.birthDate,
      city: household?.city,
      exactAddress: household?.hasExactAddress == true ? household!.oneLineAddress : null,
      phoneNumber: p.phoneNumber,
      relationLabel: p.relationLabel,
      category: p.relationCategory,
      tier: p.tier,
      isSelf: p.isSelf,
      isDeceased: p.isDeceased,
      deathYear: p.deathDate?.year,
      canEdit: p.canEdit,
      householdId: p.householdId,
      photoUrl: p.photoUrl,
    );
  }
}
