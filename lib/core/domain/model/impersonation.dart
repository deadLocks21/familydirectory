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
