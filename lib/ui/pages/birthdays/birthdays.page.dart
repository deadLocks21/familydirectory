import 'package:familydirectory/core/application/dtos/birthday.dto.dart';
import 'package:familydirectory/core/domain/services/calendar.repository.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/auth/providers/auth.providers.dart';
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
              // Le jeton d'abonnement est un secret personnel, hors du champ de
              // « voir ce que la personne voit » : refusé côté serveur pendant
              // une observation, donc pas proposé ici (BRIEF §10.4).
              if (!ref.watch(isImpersonatingProvider)) ...[
                _SubscribeCard(),
                const SizedBox(height: 8),
              ],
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

  /// Régénérer casse définitivement tous les abonnements en cours, et l'échec
  /// est invisible : un agenda abonné à une URL morte n'affiche pas d'erreur,
  /// il cesse simplement de se mettre à jour. D'où la confirmation, qui énonce
  /// la conséquence plutôt que de demander « es-tu sûr ? ».
  Future<void> _confirmRotate() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Régénérer le lien ?'),
        content: const Text(
          "L'ancien lien cessera aussitôt de fonctionner. Les agendas qui y sont "
          "déjà abonnés — le tien, et ceux à qui tu l'aurais transmis — arrêteront "
          "de se mettre à jour, sans afficher d'erreur. Il faudra se réabonner "
          "avec le nouveau lien.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Régénérer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final feed = await ref.read(calendarServiceProvider).rotate();
      if (mounted) {
        setState(() => _feed = feed);
        _snack('Nouveau lien créé. Réabonne ton agenda.');
      }
    } catch (_) {
      if (mounted) _snack('Impossible de régénérer le lien. Réessaie plus tard.');
    }
  }

  /// Les deux gestes côte à côte, l'emphase allant à celui qui mène au bout le
  /// plus vite ici. Le secondaire porte une bordure explicite : celle d'un
  /// `OutlinedButton` par défaut se fond dans le fond `accentSoft` de la carte,
  /// au point de le faire passer pour un titre plutôt que pour un bouton.
  Widget _actionRow(AppColors colors) {
    final primary = calendarPrimaryAction(platform: defaultTargetPlatform, isWeb: kIsWeb);

    // `Flexible` + ellipsis plutôt que les constructeurs `.icon` : à deux
    // boutons côte à côte, un libellé un peu long ferait déborder la ligne au
    // lieu de se réduire. Ici il rétrécit, sans jamais casser la mise en page.
    Widget content(IconData icon, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 6),
        Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
      ],
    );

    Widget filled(IconData icon, String label, VoidCallback? onPressed) => FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      child: content(icon, label),
    );

    Widget outlined(IconData icon, String label, VoidCallback? onPressed) => OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        foregroundColor: colors.onAccentSoft,
        side: BorderSide(color: colors.onAccentSoft.withValues(alpha: 0.5)),
      ),
      child: content(icon, label),
    );

    final subscribeLabel = calendarSubscriptionLabel(_mode);
    final subscribeIcon = _mode == CalendarSubscriptionMode.webcal
        ? Icons.event_available_outlined
        : Icons.help_outline;
    final onSubscribe = _subscribing ? null : () => _subscribe(_feed!);
    final isSubscribePrimary = primary == CalendarPrimaryAction.subscribe;

    final subscribe = isSubscribePrimary
        ? filled(subscribeIcon, subscribeLabel, onSubscribe)
        : outlined(subscribeIcon, subscribeLabel, onSubscribe);
    final email = isSubscribePrimary
        ? outlined(Icons.mail_outline, calendarEmailLabel, _emailInstructions)
        : filled(Icons.mail_outline, calendarEmailLabel, _emailInstructions);

    // Le geste mis en avant vient en premier dans l'ordre de lecture, et prend
    // la largeur restante. Deux moitiés égales gaspillaient : le libellé court
    // gardait de la place inutilisée pendant que le long se faisait tronquer.
    // Ici le secondaire prend ce qu'il lui faut, le primaire absorbe le reste —
    // ce qui renforce la hiérarchie au passage.
    final children = isSubscribePrimary ? [subscribe, email] : [email, subscribe];
    return Row(
      children: [
        Expanded(child: children[0]),
        const SizedBox(width: 8),
        // `flex: 0` : le secondaire sort du partage et se dimensionne sur son
        // contenu, tout en restant borné par la largeur restante (le libellé
        // s'abrège au lieu de déborder). Un `Flexible` ordinaire aurait repris
        // une moitié, ce qui est précisément le gaspillage qu'on corrige.
        Flexible(flex: 0, child: children[1]),
      ],
    );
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
              // Les gestes d'abord, le lien brut ensuite : c'est un détail
              // technique que la plupart des gens n'auront jamais à regarder.
              // Côte à côte, et l'emphase va à celui qui mène au bout le plus
              // vite depuis cette plateforme.
              _actionRow(colors),
              if (calendarSubscriptionHint(_mode) case final hint?) ...[
                const SizedBox(height: 8),
                Text(
                  hint,
                  style: TextStyle(color: colors.onAccentSoft, fontSize: 12),
                ),
              ],
              const SizedBox(height: 16),
              Divider(color: colors.onAccentSoft.withValues(alpha: 0.2), height: 1),
              const SizedBox(height: 12),
              _LinkField(url: _feed!.webcalUrl, onTap: () => _copy(_feed!)),
              const SizedBox(height: 8),
              // L'avertissement et son remède au même endroit : on lit que le
              // lien est secret, et le recours est juste en dessous. Un vrai
              // bouton plutôt qu'un fragment de texte cliquable — dans un
              // paragraphe de 12 px, la cible aurait été trop petite pour une
              // action qu'on ne déclenche qu'en situation de fuite.
              Text(
                "Ce lien est secret : qui l'a peut voir ces anniversaires.",
                style: TextStyle(color: colors.onAccentSoft, fontSize: 12),
              ),
              TextButton(
                onPressed: _confirmRotate,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  minimumSize: const Size(0, 40),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  alignment: Alignment.centerLeft,
                  textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                child: const Text('Il a fuité ? Régénérer le lien'),
              ),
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

/// Le lien, tapotable pour le copier. L'icône porte l'affordance : sans elle,
/// rien ne dirait qu'un bloc de texte réagit au toucher.
class _LinkField extends StatelessWidget {
  final String url;
  final VoidCallback onTap;
  const _LinkField({required this.url, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Semantics(
      button: true,
      label: 'Copier le lien de ton agenda',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  url,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onAccentSoft,
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.copy, size: 18, color: colors.onAccentSoft),
            ],
          ),
        ),
      ),
    );
  }
}
