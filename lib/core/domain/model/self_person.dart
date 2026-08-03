import 'package:familydirectory/core/domain/model/enums.dart';

/// Fiche complète de la personne connectée (`GET /me` / verify-otp).
class SelfPerson {
  final String id;
  final String firstName;
  final String lastName;
  final String? maidenName;
  final Gender gender;
  final DateTime? birthDate;
  final DateTime? deathDate;
  final String? phoneNumber;
  final Role role;

  /// Droit d'observer **n'importe qui, dans n'importe quelle famille**
  /// (BRIEF §10.4) : il lève à la fois le refus sur un pair super admin et la
  /// borne du tenant. Faux partout par défaut, accordé fiche par fiche en ligne
  /// de commande — l'app ne fait que le lire, elle ne sait pas le poser.
  final bool canImpersonateAnyone;
  final bool claimed;
  final String? photoUrl;
  final String? householdId;

  const SelfPerson({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.gender,
    required this.role,
    required this.claimed,
    this.canImpersonateAnyone = false,
    this.maidenName,
    this.birthDate,
    this.deathDate,
    this.phoneNumber,
    this.photoUrl,
    this.householdId,
  });

  String get fullName => '$firstName $lastName';

  factory SelfPerson.fromJson(Map<String, dynamic> json) => SelfPerson(
    id: json['id'] as String,
    firstName: json['first_name'] as String,
    lastName: json['last_name'] as String,
    maidenName: json['maiden_name'] as String?,
    gender: Gender.fromWire(json['gender'] as String?),
    birthDate: _date(json['birth_date'] as String?),
    deathDate: _date(json['death_date'] as String?),
    phoneNumber: json['phone_number'] as String?,
    role: Role.fromWire(json['role'] as String?),
    canImpersonateAnyone: json['can_impersonate_anyone'] as bool? ?? false,
    claimed: json['claimed'] as bool? ?? false,
    photoUrl: json['photo_url'] as String?,
    householdId: json['household_id'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'first_name': firstName,
    'last_name': lastName,
    'maiden_name': maidenName,
    'gender': gender.wire,
    'birth_date': _dateStr(birthDate),
    'death_date': _dateStr(deathDate),
    'phone_number': phoneNumber,
    'role': role.wire,
    'can_impersonate_anyone': canImpersonateAnyone,
    'claimed': claimed,
    'photo_url': photoUrl,
    'household_id': householdId,
  };

  static DateTime? _date(String? value) => value == null ? null : DateTime.tryParse(value);
  static String? _dateStr(DateTime? value) =>
      value?.toIso8601String().substring(0, 10);
}
