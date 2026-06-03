import 'package:family_directory/core/domain/model/enums.dart';

/// Une personne telle qu'exposée par la vue égocentrée filtrée du serveur
/// (BRIEF §8). Porte déjà le libellé du lien, le tier et le droit d'édition —
/// l'app ne recalcule rien (la parenté est calculée serveur, cf. ARCHITECTURE §1).
class Person {
  final String id;
  final String firstName;
  final String lastName;
  final String? maidenName;
  final Gender gender;
  final DateTime? birthDate;
  final DateTime? deathDate;
  final Role role;
  final bool claimed;
  final String? photoUrl;
  final String? bio;
  final String? householdId;
  final String? phoneNumber; // null hors tier A (filtré serveur)
  final String relationLabel; // « Mère », « Cousin germain », « Moi »
  final LinkCategory relationCategory;
  final VisibilityTier tier;
  final bool isDeceased;
  final bool canEdit;

  const Person({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.gender,
    required this.role,
    required this.claimed,
    required this.relationLabel,
    required this.relationCategory,
    required this.tier,
    required this.isDeceased,
    required this.canEdit,
    this.maidenName,
    this.birthDate,
    this.deathDate,
    this.photoUrl,
    this.bio,
    this.householdId,
    this.phoneNumber,
  });

  String get fullName => '$firstName $lastName';
  bool get isSelf => relationCategory == LinkCategory.self;

  factory Person.fromJson(Map<String, dynamic> json) => Person(
    id: json['id'] as String,
    firstName: json['first_name'] as String,
    lastName: json['last_name'] as String,
    maidenName: json['maiden_name'] as String?,
    gender: Gender.fromWire(json['gender'] as String?),
    birthDate: _date(json['birth_date'] as String?),
    deathDate: _date(json['death_date'] as String?),
    role: Role.fromWire(json['role'] as String?),
    claimed: json['claimed'] as bool? ?? false,
    photoUrl: json['photo_url'] as String?,
    bio: json['bio'] as String?,
    householdId: json['household_id'] as String?,
    phoneNumber: json['phone_number'] as String?,
    relationLabel: json['relation_label'] as String? ?? '',
    relationCategory: LinkCategory.fromWire(json['relation_category'] as String?),
    tier: VisibilityTier.fromWire(json['tier'] as String?),
    isDeceased: json['is_deceased'] as bool? ?? false,
    canEdit: json['can_edit'] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'first_name': firstName,
    'last_name': lastName,
    'maiden_name': maidenName,
    'gender': gender.wire,
    'birth_date': _dateStr(birthDate),
    'death_date': _dateStr(deathDate),
    'role': role.wire,
    'claimed': claimed,
    'photo_url': photoUrl,
    'bio': bio,
    'household_id': householdId,
    'phone_number': phoneNumber,
    'relation_label': relationLabel,
    'relation_category': relationCategory.name,
    'tier': tier == VisibilityTier.extended ? 'B' : 'A',
    'is_deceased': isDeceased,
    'can_edit': canEdit,
  };

  static DateTime? _date(String? value) => value == null ? null : DateTime.tryParse(value);
  static String? _dateStr(DateTime? value) =>
      value?.toIso8601String().substring(0, 10);
}
