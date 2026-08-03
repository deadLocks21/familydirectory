import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';

/// Autorisation d'**observation** délivrée par le serveur (BRIEF §10.4).
///
/// Un jeton court, en lecture seule, qui porte la vue d'une autre personne. Le
/// device reste celui du super admin : c'est pour ça qu'il n'y a rien d'autre
/// ici que le jeton et la cible.
class ImpersonationGrant {
  final String jwt;
  final SelfPerson person;
  final DateTime expiresAt;

  const ImpersonationGrant({
    required this.jwt,
    required this.person,
    required this.expiresAt,
  });

  factory ImpersonationGrant.fromJson(Map<String, dynamic> json) => ImpersonationGrant(
    jwt: json['jwt'] as String,
    person: SelfPerson.fromJson(json['person'] as Map<String, dynamic>),
    expiresAt:
        DateTime.tryParse(json['expires_at'] as String? ?? '') ??
        DateTime.now().add(const Duration(minutes: 15)),
  );
}

/// Une cible d'observation possible (BRIEF §10.4).
///
/// Volontairement plus pauvre qu'une [SelfPerson] : ce qui traverse la frontière
/// entre familles se réduit à ce qu'il faut pour **choisir** — un nom, un rôle,
/// et si la fiche est réclamée. Ni téléphone, ni adresse, ni date de naissance,
/// c'est-à-dire rien de ce qui fait la valeur d'un annuaire familial. Le détail
/// n'apparaît qu'une fois l'observation ouverte, sous la vue de la personne
/// observée — et alors il est à elle, pas à nous.
class ImpersonationCandidate {
  final String id;
  final String firstName;
  final String lastName;
  final Role role;
  final bool claimed;

  const ImpersonationCandidate({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.claimed,
  });

  String get fullName => '$firstName $lastName';

  factory ImpersonationCandidate.fromJson(Map<String, dynamic> json) => ImpersonationCandidate(
    id: json['id'] as String,
    firstName: json['first_name'] as String,
    lastName: json['last_name'] as String,
    role: Role.fromWire(json['role'] as String?),
    claimed: json['claimed'] as bool? ?? false,
  );
}

/// Les cibles d'une famille. Le nom de la tribu n'est pas décoratif : sur une
/// instance qui en héberge plusieurs, une liste de prénoms sans elle ne veut
/// rien dire.
class CandidateFamily {
  final String id;
  final String name;
  final List<ImpersonationCandidate> persons;

  const CandidateFamily({required this.id, required this.name, required this.persons});

  factory CandidateFamily.fromJson(Map<String, dynamic> json) => CandidateFamily(
    id: json['id'] as String,
    name: json['name'] as String,
    persons: ((json['persons'] as List<dynamic>?) ?? const [])
        .map((e) => ImpersonationCandidate.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}
