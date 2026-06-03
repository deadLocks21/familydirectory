import 'package:family_directory/core/domain/services/calendar.repository.dart';

/// Abonnement au flux d'anniversaires (BRIEF §6.6).
class CalendarService {
  final CalendarRepository _calendar;
  const CalendarService(this._calendar);

  Future<CalendarFeed> feed() => _calendar.fetchFeed();
  Future<CalendarFeed> rotate() => _calendar.rotateFeed();
}
