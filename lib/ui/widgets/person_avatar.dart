import 'package:family_directory/core/application/dtos/person.dto.dart';
import 'package:family_directory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';

class PersonAvatar extends StatelessWidget {
  final PersonDto person;
  final double radius;
  const PersonAvatar({super.key, required this.person, this.radius = 24});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bg = person.isDeceased ? colors.deceased : colors.accent;
    if (person.photoUrl != null && person.photoUrl!.isNotEmpty) {
      return CircleAvatar(radius: radius, backgroundImage: NetworkImage(person.photoUrl!));
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: bg,
      child: Text(
        person.initials,
        style: TextStyle(
          color: colors.onAccent,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.7,
        ),
      ),
    );
  }
}
