/// Sac mutable d'attributs d'identité transverses attachés à chaque
/// enregistrement via le resolver dynamique de `LoggerApplicationService`.
///
/// Détenu par un unique provider keepAlive pour rester stable sur toute la
/// durée de vie de l'app :
///
/// - [sessionId] est fixé à la construction (un par lancement) — chaque
///   ligne de log d'une même exécution le partage, donc une session est
///   reconstituable dans Signoz en filtrant sur `session.id`.
/// - [deviceId] démarre à null et est renseigné une fois au démarrage, après
///   la lecture asynchrone du stockage. En attendant, les logs l'omettent.
class LogContext {
  final String sessionId;
  String? deviceId;

  LogContext({required this.sessionId, this.deviceId});

  Map<String, Object?> toAttributes() => {
    'session.id': sessionId,
    if (deviceId != null) 'device.id': deviceId,
  };
}
