import 'package:family_directory/core/domain/model/household.dart';
import 'package:family_directory/core/domain/model/links.dart';
import 'package:family_directory/core/domain/model/person.dart';

/// La vue égocentrée filtrée : un seul appel alimente Annuaire / Carte / Arbre
/// (BRIEF §8.5, ARCHITECTURE §11).
class EgocentricView {
  final String egoId;
  final List<Person> persons;
  final List<Household> households;
  final List<ParentChild> parentChild;
  final List<FamilyUnion> unions;

  const EgocentricView({
    required this.egoId,
    required this.persons,
    required this.households,
    required this.parentChild,
    required this.unions,
  });

  Household? householdById(String? id) {
    if (id == null) return null;
    for (final h in households) {
      if (h.id == id) return h;
    }
    return null;
  }

  factory EgocentricView.fromJson(Map<String, dynamic> json) => EgocentricView(
    egoId: json['ego_id'] as String,
    persons: (json['persons'] as List<dynamic>)
        .map((e) => Person.fromJson(e as Map<String, dynamic>))
        .toList(),
    households: ((json['households'] as List<dynamic>?) ?? const [])
        .map((e) => Household.fromJson(e as Map<String, dynamic>))
        .toList(),
    parentChild: ((json['parent_child'] as List<dynamic>?) ?? const [])
        .map((e) => ParentChild.fromJson(e as Map<String, dynamic>))
        .toList(),
    unions: ((json['unions'] as List<dynamic>?) ?? const [])
        .map((e) => FamilyUnion.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  Map<String, dynamic> toJson() => {
    'ego_id': egoId,
    'persons': persons.map((p) => p.toJson()).toList(),
    'households': households.map((h) => h.toJson()).toList(),
    'parent_child': parentChild.map((l) => l.toJson()).toList(),
    'unions': unions.map((u) => u.toJson()).toList(),
  };
}

/// Brouillon de création de personne (parcours « Ajouter un membre »).
class NewPerson {
  final String firstName;
  final String lastName;
  final String? maidenName;
  final String gender;
  final DateTime? birthDate;
  final String? phoneNumber;
  final String? householdId;
  final NewPersonLink? link;

  const NewPerson({
    required this.firstName,
    required this.lastName,
    required this.gender,
    this.maidenName,
    this.birthDate,
    this.phoneNumber,
    this.householdId,
    this.link,
  });
}

class NewPersonLink {
  final String anchorId;
  final String type; // parent | child | spouse
  const NewPersonLink({required this.anchorId, required this.type});
}

/// Patch d'édition d'une personne (champs absents = inchangés).
class PersonPatch {
  final String? firstName;
  final String? lastName;
  final String? maidenName;
  final String? gender;
  final DateTime? birthDate;
  final DateTime? deathDate;
  final bool deathDateProvided;
  final String? phoneNumber;
  final bool phoneNumberProvided;
  final String? householdId;
  final bool householdIdProvided;
  final String? bio;

  const PersonPatch({
    this.firstName,
    this.lastName,
    this.maidenName,
    this.gender,
    this.birthDate,
    this.deathDate,
    this.deathDateProvided = false,
    this.phoneNumber,
    this.phoneNumberProvided = false,
    this.householdId,
    this.householdIdProvided = false,
    this.bio,
  });

  Map<String, dynamic> toJson() => {
    if (firstName != null) 'first_name': firstName,
    if (lastName != null) 'last_name': lastName,
    if (maidenName != null) 'maiden_name': maidenName,
    if (gender != null) 'gender': gender,
    if (birthDate != null) 'birth_date': birthDate!.toIso8601String().substring(0, 10),
    if (deathDateProvided)
      'death_date': deathDate?.toIso8601String().substring(0, 10),
    if (phoneNumberProvided) 'phone_number': phoneNumber,
    if (householdIdProvided) 'household_id': householdId,
    if (bio != null) 'bio': bio,
  };
}

/// Brouillon de foyer.
class NewHousehold {
  final String? label;
  final String addressLine1;
  final String? addressLine2;
  final String postalCode;
  final String city;
  final String? region;
  final String country;
  final String? assignPersonId;

  const NewHousehold({
    required this.addressLine1,
    required this.postalCode,
    required this.city,
    required this.country,
    this.label,
    this.addressLine2,
    this.region,
    this.assignPersonId,
  });

  Map<String, dynamic> toJson() => {
    if (label != null) 'label': label,
    'address_line1': addressLine1,
    if (addressLine2 != null) 'address_line2': addressLine2,
    'postal_code': postalCode,
    'city': city,
    if (region != null) 'region': region,
    'country': country,
    if (assignPersonId != null) 'assign_person_id': assignPersonId,
  };
}
