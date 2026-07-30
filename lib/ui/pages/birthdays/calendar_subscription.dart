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

enum CalendarSubscriptionMode {
  /// Ouvre `webcal://` — le système propose lui-même l'abonnement.
  webcal,

  /// Ouvre le formulaire d'ajout de Google Agenda, pré-rempli avec le flux.
  googleCalendarWeb,
}

CalendarSubscriptionMode calendarSubscriptionMode({
  required TargetPlatform platform,
  required bool isWeb,
}) {
  if (isWeb) return CalendarSubscriptionMode.googleCalendarWeb;
  return switch (platform) {
    TargetPlatform.iOS || TargetPlatform.macOS => CalendarSubscriptionMode.webcal,
    _ => CalendarSubscriptionMode.googleCalendarWeb,
  };
}

/// URL à ouvrir pour déclencher l'abonnement.
Uri calendarSubscriptionUri(CalendarFeed feed, CalendarSubscriptionMode mode) => switch (mode) {
  CalendarSubscriptionMode.webcal => Uri.parse(feed.webcalUrl),
  // `cid` est le paramètre historique d'ajout d'agenda par URL de Google. On lui
  // passe la forme `webcal://` : Google la reconnaît comme un abonnement (donc
  // rafraîchi), là où une URL https peut être traitée comme un import unique,
  // figé — exactement ce qu'on ne veut pas.
  CalendarSubscriptionMode.googleCalendarWeb => Uri.https('calendar.google.com', '/calendar/render', {
    'cid': feed.webcalUrl,
  }),
};

String calendarSubscriptionLabel(CalendarSubscriptionMode mode) => switch (mode) {
  CalendarSubscriptionMode.webcal => 'Ajouter à mon agenda',
  CalendarSubscriptionMode.googleCalendarWeb => 'Ajouter à Google Agenda',
};

/// Explication affichée sous les boutons quand l'abonnement passe par le web.
String? calendarSubscriptionHint(CalendarSubscriptionMode mode) => switch (mode) {
  CalendarSubscriptionMode.webcal => null,
  CalendarSubscriptionMode.googleCalendarWeb =>
    "Google Agenda ne sait ajouter un agenda que depuis le web : confirme dans "
        "la page qui s'ouvre, puis l'agenda apparaîtra dans l'app.",
};
