import 'package:familydirectory/core/application/dtos/birthday.dto.dart';
import 'package:familydirectory/core/domain/services/calendar.repository.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/ui/pages/birthdays/calendar_subscription.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/person_avatar.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

class BirthdaysPage extends ConsumerWidget {
  const BirthdaysPage({super.key});

  String _countdown(BirthdayDto b) {
    if (b.isToday) return "Aujourd'hui 🎉";
    if (b.daysUntil == 1) return 'Demain';
    return 'dans ${b.daysUntil} j';
  }

  /// Date de naissance + âge au prochain anniversaire : « 12/05/1990 · 36 ans ».
  String _birthLine(BirthdayDto b) {
    final d = b.person.birthDate;
    if (d == null) return '${b.turningAge} ans';
    final date = '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    return '$date · ${b.turningAge} ans';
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
  bool _subscribing = false;

  CalendarSubscriptionMode get _mode =>
      calendarSubscriptionMode(platform: defaultTargetPlatform, isWeb: kIsWeb);

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final feed = await ref.read(calendarServiceProvider).feed();
      if (mounted) setState(() => _feed = feed);
    } catch (_) {
      // Sans ce message, un échec ici ne produisait rien du tout à l'écran :
      // le bouton semblait mort, sans le moindre indice de ce qui clochait.
      if (mounted) _snack("Impossible d'obtenir le lien. Réessaie plus tard.");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _copy(CalendarFeed feed) {
    Clipboard.setData(ClipboardData(text: feed.webcalUrl));
    _snack('Lien copié — colle-le dans ton agenda.');
  }

  /// Ouvre l'abonnement, en dégradant par paliers plutôt qu'en échouant :
  /// le mode prévu, puis une ouverture externe simple si l'appareil ne sait pas
  /// le servir (pas d'onglet personnalisé, par exemple), puis le copier-coller.
  Future<void> _subscribe(CalendarFeed feed) async {
    final plan = calendarLaunchPlan(
      feed: feed,
      platform: defaultTargetPlatform,
      isWeb: kIsWeb,
    );
    setState(() => _subscribing = true);
    try {
      var opened = false;
      try {
        opened = await launchUrl(
          plan.uri,
          mode: plan.launchMode,
          webOnlyWindowName: plan.webWindowName,
        );
      } catch (_) {
        opened = false;
      }
      if (!opened && plan.launchMode != LaunchMode.externalApplication) {
        opened = await launchUrl(plan.uri, mode: LaunchMode.externalApplication);
      }
      if (!opened && mounted) _copy(feed);
    } catch (_) {
      if (mounted) _copy(feed);
    } finally {
      if (mounted) setState(() => _subscribing = false);
    }
  }

  /// Demande l'adresse puis envoie les instructions. L'adresse n'est ni
  /// pré-remplie ni conservée : l'app n'en connaît aucune (l'identité est le
  /// numéro de téléphone), et un lien secret ne doit pas partir sur une adresse
  /// devinée.
  Future<void> _emailInstructions() async {
    final email = await showDialog<String>(
      context: context,
      builder: (_) => const _EmailDialog(),
    );
    if (email == null || !mounted) return;

    try {
      await ref.read(calendarServiceProvider).emailInstructions(email);
      if (mounted) _snack('Instructions envoyées à $email.');
    } catch (_) {
      if (mounted) _snack("L'envoi a échoué. Réessaie, ou copie le lien.");
    }
  }

  Future<void> _rotate() async {
    try {
      final feed = await ref.read(calendarServiceProvider).rotate();
      if (mounted) setState(() => _feed = feed);
    } catch (_) {
      if (mounted) _snack('Impossible de régénérer le lien. Réessaie plus tard.');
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
              // Wrap plutôt que Row : trois actions ne tiennent pas sur une ligne
              // sur un écran étroit.
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: _subscribing ? null : () => _subscribe(_feed!),
                    icon: const Icon(Icons.event_available_outlined),
                    label: Text(calendarSubscriptionLabel(_mode)),
                  ),
                  OutlinedButton.icon(
                    onPressed: _emailInstructions,
                    icon: const Icon(Icons.mail_outline),
                    label: const Text('Recevoir par mail'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _copy(_feed!),
                    icon: const Icon(Icons.copy),
                    label: const Text('Copier'),
                  ),
                  TextButton(onPressed: _rotate, child: const Text('Régénérer')),
                ],
              ),
              if (calendarSubscriptionHint(_mode) case final hint?) ...[
                const SizedBox(height: 8),
                Text(
                  hint,
                  style: TextStyle(color: colors.onAccentSoft, fontSize: 12),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// Saisie de l'adresse d'envoi. Renvoie l'adresse validée, ou `null` si annulé.
class _EmailDialog extends StatefulWidget {
  const _EmailDialog();

  @override
  State<_EmailDialog> createState() => _EmailDialogState();
}

class _EmailDialogState extends State<_EmailDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    final error = validateEmail(value);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Recevoir les instructions'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Tu recevras un lien vers la marche à suivre, à ouvrir de préférence "
            "sur un ordinateur.",
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            decoration: InputDecoration(
              labelText: 'Ton adresse e-mail',
              hintText: 'prenom@exemple.fr',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 12),
          // Le mail transporte un lien secret : le dire ici, au moment où
          // l'adresse se tape, est le seul endroit où ça peut éviter l'erreur.
          Text(
            "Ce lien donne accès aux anniversaires de ta tribu : vérifie "
            "l'adresse avant d'envoyer.",
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Annuler')),
        FilledButton(onPressed: _submit, child: const Text('Envoyer')),
      ],
    );
  }
}
