import 'package:family_directory/core/domain/services/calendar.repository.dart';
import 'package:family_directory/infrastructure/in_memory/in_memory_backend.dart';

class InMemoryCalendarRepository implements CalendarRepository {
  final InMemoryBackend _backend;
  InMemoryCalendarRepository([InMemoryBackend? backend])
    : _backend = backend ?? InMemoryBackend.instance;

  CalendarFeed _feed(String token) => CalendarFeed(
    token: token,
    url: 'https://demo.matribu.app/calendar/$token/birthdays.ics',
    webcalUrl: 'webcal://demo.matribu.app/calendar/$token/birthdays.ics',
  );

  @override
  Future<CalendarFeed> fetchFeed() async => _feed(_backend.calendarToken());

  @override
  Future<CalendarFeed> rotateFeed() async => _feed(_backend.rotateCalendarToken());
}
