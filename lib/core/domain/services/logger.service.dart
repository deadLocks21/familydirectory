/// Journalisation transverse (PUR : pas de dépendance Flutter).
abstract interface class LoggerService {
  void info(String event, {Map<String, Object?> attrs});
  void warn(String event, {Object? error, StackTrace? stack});
  void error(String event, {Object? error, StackTrace? stack});
}
