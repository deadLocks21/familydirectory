import 'package:familydirectory/core/application/dtos/person.dto.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';

class PersonAvatar extends StatelessWidget {
  final PersonDto person;
  final double radius;
  const PersonAvatar({super.key, required this.person, this.radius = 24});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    // Défunt : fond taupe doux plutôt qu'un aplat gris. On veut un portrait
    // qui a passé, pas une pastille éteinte.
    final (bg, fg) = person.isDeceased
        ? (colors.deceasedSoft, colors.onDeceasedSoft)
        : (colors.accent, colors.onAccent);
    if (person.photoUrl != null && person.photoUrl!.isNotEmpty) {
      return CircleAvatar(radius: radius, backgroundImage: NetworkImage(person.photoUrl!));
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: bg,
      child: Text(
        person.initials,
        style: TextStyle(
          color: fg,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.7,
        ),
      ),
    );
  }
}
