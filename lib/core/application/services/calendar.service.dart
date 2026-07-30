import 'package:familydirectory/core/domain/services/calendar.repository.dart';

/// Abonnement au flux d'anniversaires (BRIEF §6.6).
class CalendarService {
  final CalendarRepository _calendar;
  const CalendarService(this._calendar);

  Future<CalendarFeed> feed() => _calendar.fetchFeed();
  Future<CalendarFeed> rotate() => _calendar.rotateFeed();
  Future<void> emailInstructions(String email) => _calendar.emailInstructions(email.trim());
}
