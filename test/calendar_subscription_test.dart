import 'package:familydirectory/core/domain/services/calendar.repository.dart';
import 'package:familydirectory/ui/pages/birthdays/calendar_subscription.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const feed = CalendarFeed(
    token: 'deadbeef',
    url: 'https://api.ma-tribu.fr/calendar/deadbeef/birthdays.ics',
    webcalUrl: 'webcal://api.ma-tribu.fr/calendar/deadbeef/birthdays.ics',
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

    test('Android passe par Google Agenda (pas de handler webcal://)', () {
      expect(
        calendarSubscriptionMode(platform: TargetPlatform.android, isWeb: false),
        CalendarSubscriptionMode.googleCalendarWeb,
      );
    });

    test('le web passe par Google Agenda, même sur un iOS mobile', () {
      expect(
        calendarSubscriptionMode(platform: TargetPlatform.iOS, isWeb: true),
        CalendarSubscriptionMode.googleCalendarWeb,
      );
    });
  });

  group("URL d'abonnement", () {
    test('mode webcal : le flux tel quel, schéma préservé', () {
      final uri = calendarSubscriptionUri(feed, CalendarSubscriptionMode.webcal);
      expect(uri.scheme, 'webcal');
      expect(uri.toString(), feed.webcalUrl);
    });

    test('mode Google : formulaire render avec le flux en cid encodé', () {
      final uri = calendarSubscriptionUri(feed, CalendarSubscriptionMode.googleCalendarWeb);
      expect(uri.host, 'calendar.google.com');
      expect(uri.path, '/calendar/render');
      // Décodé, le cid doit être le webcal (et non l'URL https, qui serait
      // traitée comme un import figé).
      expect(uri.queryParameters['cid'], feed.webcalUrl);
      // Encodé, les `:` et `/` du schéma ne doivent pas fuiter brut.
      expect(uri.query, contains('webcal%3A%2F%2F'));
    });
  });

  test("l'explication n'apparaît que pour le détour Google", () {
    expect(calendarSubscriptionHint(CalendarSubscriptionMode.webcal), isNull);
    expect(calendarSubscriptionHint(CalendarSubscriptionMode.googleCalendarWeb), isNotNull);
  });
}
