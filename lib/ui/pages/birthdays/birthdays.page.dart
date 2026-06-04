import 'package:familydirectory/core/application/dtos/birthday.dto.dart';
import 'package:familydirectory/core/domain/services/calendar.repository.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/ui/router/app_router.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/person_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class BirthdaysPage extends ConsumerWidget {
  const BirthdaysPage({super.key});

  String _countdown(BirthdayDto b) {
    if (b.isToday) return "Aujourd'hui 🎉";
    if (b.daysUntil == 1) return 'Demain';
    return 'dans ${b.daysUntil} j';
  }

  /// Date de naissance + âge actuel : « 12/05/1990 · 35 ans ».
  String _birthLine(BirthdayDto b) {
    final d = b.person.birthDate;
    if (d == null) return '${b.turningAge} ans';
    final date = '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    final age = b.person.age;
    return age != null ? '$date · $age ans' : date;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final viewAsync = ref.watch(egocentricViewProvider);
    final service = ref.watch(directoryServiceProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Anniversaires')),
      body: viewAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (view) {
          final birthdays = service.birthdays(view);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SubscribeCard(),
              const SizedBox(height: 8),
              if (birthdays.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text('Aucun anniversaire connu.', style: TextStyle(color: colors.textMuted)),
                  ),
                ),
              for (final b in birthdays)
                Card(
                  color: colors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: colors.outline),
                  ),
                  child: ListTile(
                    leading: PersonAvatar(person: b.person, radius: 20),
                    title: Text(b.person.fullName),
                    subtitle: Text(_birthLine(b)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_countdown(b), style: TextStyle(color: colors.textMuted, fontSize: 12)),
                        const SizedBox(width: 8),
                        const Icon(Icons.cake_outlined),
                      ],
                    ),
                    onTap: () => context.push(AppRoutes.person(b.person.id)),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SubscribeCard extends ConsumerStatefulWidget {
  @override
  ConsumerState<_SubscribeCard> createState() => _SubscribeCardState();
}

class _SubscribeCardState extends ConsumerState<_SubscribeCard> {
  CalendarFeed? _feed;
  bool _loading = false;

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final feed = await ref.read(calendarServiceProvider).feed();
      if (mounted) setState(() => _feed = feed);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Card(
      color: colors.accentSoft,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Abonne ton agenda',
              style: TextStyle(color: colors.onAccentSoft, fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(
              'Reçois automatiquement tous les anniversaires de ta tribu.',
              style: TextStyle(color: colors.onAccentSoft, fontSize: 13),
            ),
            const SizedBox(height: 12),
            if (_feed == null)
              FilledButton.icon(
                onPressed: _loading ? null : _load,
                icon: const Icon(Icons.calendar_month_outlined),
                label: const Text('Obtenir le lien'),
              )
            else ...[
              SelectableText(_feed!.webcalUrl, style: TextStyle(color: colors.onAccentSoft, fontSize: 12)),
              const SizedBox(height: 8),
              Row(
                children: [
                  FilledButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: _feed!.webcalUrl));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Lien copié — colle-le dans ton agenda.')),
                      );
                    },
                    icon: const Icon(Icons.copy),
                    label: const Text('Copier'),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () async {
                      final feed = await ref.read(calendarServiceProvider).rotate();
                      if (mounted) setState(() => _feed = feed);
                    },
                    child: const Text('Régénérer'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
