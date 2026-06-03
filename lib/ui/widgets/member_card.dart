import 'package:family_directory/core/application/dtos/person.dto.dart';
import 'package:family_directory/ui/theme/app_colors.dart';
import 'package:family_directory/ui/widgets/link_pill.dart';
import 'package:family_directory/ui/widgets/person_avatar.dart';
import 'package:flutter/material.dart';

/// Carte-membre (BRIEF §11.4) : avatar, nom, ville, pastille de lien.
class MemberCard extends StatelessWidget {
  final PersonDto person;
  final VoidCallback? onTap;
  const MemberCard({super.key, required this.person, this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.outline),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              PersonAvatar(person: person),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      person.fullName,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        if (person.city != null) ...[
                          Icon(Icons.place_outlined, size: 14, color: colors.textMuted),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              person.city!,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: colors.textMuted, fontSize: 13),
                            ),
                          ),
                        ] else
                          Text(
                            'Sans adresse',
                            style: TextStyle(color: colors.textMuted, fontSize: 13),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              LinkPill(label: person.relationLabel, category: person.category),
            ],
          ),
        ),
      ),
    );
  }
}
