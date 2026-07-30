// Comment déclencher l'abonnement au flux .ics selon la plateforme (BRIEF §6.6).
//
// iOS et macOS savent ouvrir une URL `webcal://` : le Calendrier système affiche
// sa feuille d'abonnement, c'est un seul geste. Android n'a aucun handler pour ce
// schéma, et Google Agenda pour Android ne permet pas de s'abonner à une URL ICS
// — le seul chemin est le formulaire « à partir de l'URL » de calendar.google.com.
// Le web dépend du handler `webcal` enregistré dans l'OS de l'utilisateur, donc
// peu fiable : on le traite comme Android.
//
// Logique volontairement pure (pas de widget, pas de plugin) pour rester testable.

import 'package:familydirectory/core/domain/services/calendar.repository.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart' show LaunchMode;

enum CalendarSubscriptionMode {
  /// Ouvre `webcal://` — le système propose lui-même l'abonnement.
  webcal,

  /// Ouvre notre page d'aide personnalisée, qui porte le lien et les marches à
  /// suivre par agenda. Préférée à un lien direct vers Google : elle couvre
  /// aussi Outlook, se transfère vers un ordinateur (le formulaire « À partir
  /// de l'URL » de Google n'existe que là), et se corrige sans republier l'app.
  helpPage,
}

CalendarSubscriptionMode calendarSubscriptionMode({
  required TargetPlatform platform,
  required bool isWeb,
}) {
  if (isWeb) return CalendarSubscriptionMode.helpPage;
  return switch (platform) {
    TargetPlatform.iOS || TargetPlatform.macOS => CalendarSubscriptionMode.webcal,
    _ => CalendarSubscriptionMode.helpPage,
  };
}

/// Comment ouvrir la destination, pour que la page d'aide reste ressentie comme
/// une étape de l'app plutôt que comme une sortie.
class CalendarLaunchPlan {
  final Uri uri;
  final LaunchMode launchMode;

  /// Nom de fenêtre côté web : `_self` reste dans l'onglet courant, ce qui crée
  /// l'historique dont dépend le bouton « Retour à l'app » de la page.
  final String? webWindowName;

  const CalendarLaunchPlan({required this.uri, required this.launchMode, this.webWindowName});
}

CalendarLaunchPlan calendarLaunchPlan({
  required CalendarFeed feed,
  required TargetPlatform platform,
  required bool isWeb,
}) {
  final mode = calendarSubscriptionMode(platform: platform, isWeb: isWeb);
  if (mode == CalendarSubscriptionMode.webcal) {
    // Passer la main au Calendrier système : c'est le but, pas une sortie subie.
    return CalendarLaunchPlan(
      uri: Uri.parse(feed.webcalUrl),
      launchMode: LaunchMode.externalApplication,
    );
  }

  final page = Uri.parse(feed.pageUrl);
  if (isWeb) {
    // Même onglet + marqueur : la page affiche alors un retour, et le geste
    // ressemble à une navigation interne au lieu d'un onglet qui surgit.
    return CalendarLaunchPlan(
      uri: page.replace(queryParameters: {...page.queryParameters, 'from': 'app'}),
      launchMode: LaunchMode.platformDefault,
      webWindowName: '_self',
    );
  }

  // Natif hors iOS : vue navigateur intégrée (onglet personnalisé sur Android).
  // Elle a son propre bouton de fermeture qui ramène dans l'app — inutile d'y
  // ajouter `from=app`, il n'y a pas d'historique où revenir.
  return CalendarLaunchPlan(uri: page, launchMode: LaunchMode.inAppBrowserView);
}

/// Libellés très courts, et ce n'est pas un choix de style : côte à côte sur un
/// écran de téléphone, chaque bouton ne dispose que d'une centaine de pixels de
/// texte une fois l'icône posée. Un mot plus long serait tronqué. Le titre de la
/// carte et l'explication en dessous portent le contexte que le mot seul omet.
String calendarSubscriptionLabel(CalendarSubscriptionMode mode) => switch (mode) {
  CalendarSubscriptionMode.webcal => 'Ajouter',
  CalendarSubscriptionMode.helpPage => 'Aide',
};

const String calendarEmailLabel = 'Par mail';

/// Laquelle des deux actions mérite l'emphase visuelle.
///
/// Ce n'est pas la même selon l'endroit d'où on regarde : ce qui compte, c'est
/// quel geste mène réellement au bout le plus vite.
enum CalendarPrimaryAction {
  /// Déclencher l'abonnement (ou ouvrir la page qui explique comment).
  subscribe,

  /// Se faire envoyer les instructions pour finir ailleurs.
  email,
}

CalendarPrimaryAction calendarPrimaryAction({
  required TargetPlatform platform,
  required bool isWeb,
}) {
  // iOS/macOS : un tap suffit, rien ne peut faire mieux.
  if (calendarSubscriptionMode(platform: platform, isWeb: isWeb) ==
      CalendarSubscriptionMode.webcal) {
    return CalendarPrimaryAction.subscribe;
  }
  // Web : on est déjà sur un navigateur, souvent sur un ordinateur — donc là où
  // Google accepte enfin l'ajout par URL. La page est le chemin direct.
  if (isWeb) return CalendarPrimaryAction.subscribe;
  // Android : le chemin réel passe par un ordinateur, puisque l'appli mobile
  // Google Agenda ne sait pas s'abonner. Se l'envoyer est le geste le plus
  // efficace, la page ne venant qu'en second.
  return CalendarPrimaryAction.email;
}

/// Validation d'adresse avant l'envoi des instructions.
///
/// Volontairement minimale : aucune regex ne prouve qu'une adresse existe, seul
/// l'envoi le fait. L'objectif est d'attraper les fautes de frappe grossières
/// — parce qu'ici une adresse erronée envoie un **lien secret** à un inconnu.
/// Renvoie `null` si l'adresse passe, sinon le message à afficher.
String? validateEmail(String raw) {
  final value = raw.trim();
  if (value.isEmpty) return 'Indique une adresse.';
  if (value.length > 254) return 'Cette adresse est trop longue.';
  if (value.contains(' ')) return "Une adresse ne contient pas d'espace.";
  final at = value.indexOf('@');
  if (at <= 0 || at != value.lastIndexOf('@')) return 'Il manque le @, ou il y en a plusieurs.';
  final domain = value.substring(at + 1);
  if (!domain.contains('.') || domain.startsWith('.') || domain.endsWith('.')) {
    return 'Le domaine semble incomplet (exemple : gmail.com).';
  }
  return null;
}

/// Explication affichée sous les boutons quand l'abonnement passe par la page.
String? calendarSubscriptionHint(CalendarSubscriptionMode mode) => switch (mode) {
  CalendarSubscriptionMode.webcal => null,
  CalendarSubscriptionMode.helpPage =>
    "Google Agenda n'accepte l'ajout d'un agenda que depuis un ordinateur. "
        "La page qui s'ouvre porte ton lien et la marche à suivre pour chaque agenda.",
};
