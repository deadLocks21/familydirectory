import 'package:flutter/material.dart';

/// Champ de date en lecture seule qui ouvre le sélecteur natif.
///
/// Partagé par toutes les feuilles de saisie (édition de fiche, naissance,
/// décès, évolution d'un couple) pour que la date se saisisse partout pareil.
class DateField extends StatelessWidget {
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final DateTime? firstDate;
  final DateTime? lastDate;

  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
  });

  static String format(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final last = lastDate ?? DateTime.now();
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? (last.isBefore(DateTime(2000)) ? last : DateTime(2000)),
          firstDate: firstDate ?? DateTime(1900),
          lastDate: last,
        );
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(label: Text(label), border: const OutlineInputBorder()),
        child: Text(value == null ? 'Choisir une date' : format(value!)),
      ),
    );
  }
}
