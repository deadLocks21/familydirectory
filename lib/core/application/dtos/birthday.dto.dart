import 'package:family_directory/core/application/dtos/person.dto.dart';

/// Un anniversaire à venir (BRIEF §5.6). `turningAge` = âge au prochain anniversaire.
class BirthdayDto {
  final PersonDto person;
  final DateTime nextOccurrence;
  final int turningAge;
  final int daysUntil;

  const BirthdayDto({
    required this.person,
    required this.nextOccurrence,
    required this.turningAge,
    required this.daysUntil,
  });

  bool get isToday => daysUntil == 0;
}
