import 'package:familydirectory/core/domain/services/calendar.repository.dart';
import 'package:familydirectory/ui/pages/birthdays/calendar_subscription.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart' show LaunchMode;

void main() {
  const feed = CalendarFeed(
    token: 'deadbeef',
    url: 'https://api.ma-tribu.fr/calendar/deadbeef/birthdays.ics',
    webcalUrl: 'webcal://api.ma-tribu.fr/calendar/deadbeef/birthdays.ics',
    pageUrl: 'https://api.ma-tribu.fr/calendar/deadbeef',
  );

  group('choix du mode', () {
    test('iOS et macOS ouvrent webcal:// directement', () {
      for (final platform in [TargetPlatform.iOS, TargetPlatform.macOS]) {
        expect(
          calendarSubscriptionMode(platform: platform, isWeb: false),
          CalendarSubscriptionMode.webcal,
        );
      }
    });

    test("Android passe par la page d'aide (pas de handler webcal://)", () {
      expect(
        calendarSubscriptionMode(platform: TargetPlatform.android, isWeb: false),
        CalendarSubscriptionMode.helpPage,
      );
    });

    test("le web passe par la page d'aide, même sur un iOS mobile", () {
      expect(
        calendarSubscriptionMode(platform: TargetPlatform.iOS, isWeb: true),
        CalendarSubscriptionMode.helpPage,
      );
    });
  });

  group('plan de lancement', () {
    test("iOS : passe la main au Calendrier, en ouverture externe", () {
      final plan = calendarLaunchPlan(feed: feed, platform: TargetPlatform.iOS, isWeb: false);
      expect(plan.uri.toString(), feed.webcalUrl);
      expect(plan.launchMode, LaunchMode.externalApplication);
      expect(plan.webWindowName, isNull);
    });

    test("Android : page d'aide en vue intégrée, sans marqueur de retour", () {
      final plan = calendarLaunchPlan(feed: feed, platform: TargetPlatform.android, isWeb: false);
      // L'onglet personnalisé a son propre bouton de fermeture : pas besoin de
      // `from=app`, et surtout pas d'historique où revenir.
      expect(plan.uri.toString(), feed.pageUrl);
      expect(plan.launchMode, LaunchMode.inAppBrowserView);
      expect(plan.webWindowName, isNull);
    });

    test('web : même onglet, avec le marqueur qui déclenche le retour', () {
      final plan = calendarLaunchPlan(feed: feed, platform: TargetPlatform.android, isWeb: true);
      expect(plan.uri.path, Uri.parse(feed.pageUrl).path);
      expect(plan.uri.queryParameters['from'], 'app');
      expect(plan.webWindowName, '_self');
    });

    test("le marqueur n'écrase pas une query déjà présente", () {
      const withQuery = CalendarFeed(
        token: 'deadbeef',
        url: 'https://api.ma-tribu.fr/calendar/deadbeef/birthdays.ics',
        webcalUrl: 'webcal://api.ma-tribu.fr/calendar/deadbeef/birthdays.ics',
        pageUrl: 'https://api.ma-tribu.fr/calendar/deadbeef?lang=fr',
      );
      final plan = calendarLaunchPlan(feed: withQuery, platform: TargetPlatform.android, isWeb: true);
      expect(plan.uri.queryParameters['lang'], 'fr');
      expect(plan.uri.queryParameters['from'], 'app');
    });
  });

  test("l'explication n'apparaît que pour le détour par la page", () {
    expect(calendarSubscriptionHint(CalendarSubscriptionMode.webcal), isNull);
    expect(calendarSubscriptionHint(CalendarSubscriptionMode.helpPage), isNotNull);
  });

  group("validation de l'adresse d'envoi", () {
    test('les adresses plausibles passent', () {
      for (final ok in ['tim@exemple.fr', 'a.b+c@sous.domaine.co.uk', '  tim@exemple.fr  ']) {
        expect(validateEmail(ok), isNull, reason: ok);
      }
    });

    test('les fautes de frappe grossières sont attrapées', () {
      // Une adresse erronée enverrait un lien secret à un inconnu : mieux vaut
      // refuser au moindre doute que d'envoyer.
      expect(validateEmail(''), isNotNull);
      expect(validateEmail('pas-une-adresse'), isNotNull);
      expect(validateEmail('a@b'), isNotNull);
      expect(validateEmail('a b@c.fr'), isNotNull);
      expect(validateEmail('a@@b.fr'), isNotNull);
      expect(validateEmail('@exemple.fr'), isNotNull);
      expect(validateEmail('tim@exemple.'), isNotNull);
      expect(validateEmail('${'a' * 250}@exemple.fr'), isNotNull);
    });
  });

  group("emphase de l'action", () {
    test('iOS : le tap direct prime, rien ne fait mieux', () {
      expect(
        calendarPrimaryAction(platform: TargetPlatform.iOS, isWeb: false),
        CalendarPrimaryAction.subscribe,
      );
    });

    test("Android : l'envoi par mail prime", () {
      // L'appli mobile Google Agenda ne sait pas s'abonner à une URL : le
      // chemin réel passe par un ordinateur, donc se l'envoyer va plus vite
      // que d'ouvrir des instructions qu'on ne pourra pas suivre ici.
      expect(
        calendarPrimaryAction(platform: TargetPlatform.android, isWeb: false),
        CalendarPrimaryAction.email,
      );
    });

    test('web : la page prime, on est déjà là où ça marche', () {
      expect(
        calendarPrimaryAction(platform: TargetPlatform.android, isWeb: true),
        CalendarPrimaryAction.subscribe,
      );
    });
  });
}
