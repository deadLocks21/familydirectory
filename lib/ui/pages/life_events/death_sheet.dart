import 'package:familydirectory/core/domain/model/person.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/date_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// « Déclarer un décès ».
///
/// Geste sobre et conséquent : la personne quitte la carte et le calendrier
/// d'anniversaires, mais reste dans l'arbre (BRIEF §11.5). Sur une fiche
/// **réclamée**, le serveur ne l'autorisera qu'à un admin — garde-fou assumé.
Future<void> showDeathSheet(BuildContext context, WidgetRef ref, {required Person person}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: _DeathSheet(person: person),
    ),
  );
}

class _DeathSheet extends ConsumerStatefulWidget {
  final Person person;
  const _DeathSheet({required this.person});

  @override
  ConsumerState<_DeathSheet> createState() => _DeathSheetState();
}

class _DeathSheetState extends ConsumerState<_DeathSheet> {
  DateTime? _date;
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    final date = _date;
    if (date == null) {
      setState(() => _error = 'Renseigne la date.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(lifeEventServiceProvider).recordDeath(
            widget.person.id,
            date,
            mode: ref.read(adminModeControllerProvider),
          );
      ref.invalidate(egocentricViewProvider);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('En mémoire', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            '${widget.person.fullName} restera dans l’arbre, et disparaîtra de la carte et des anniversaires.',
            style: TextStyle(color: colors.textMuted),
          ),
          const SizedBox(height: 16),
          DateField(
            label: 'Date du décès',
            value: _date,
            firstDate: widget.person.birthDate,
            onChanged: (d) => setState(() {
              _date = d;
              _error = null;
            }),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: colors.terracotta)),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Enregistrer'),
            ),
          ),
        ],
      ),
    );
  }
}
