import 'package:familydirectory/core/domain/model/log_level.dart';

/// Contrat d'émission d'enregistrements de log (PUR : pas de dépendance
/// Flutter).
///
/// Port domaine pour la journalisation. Les implémentations vivent dans
/// `lib/infrastructure/logger/` :
///
/// - `ConsoleLoggerService`   — affiche dans la console de dev.
/// - `SignozLoggerService`    — expédie les logs en OTLP/HTTP vers Signoz.
/// - `CompositeLoggerService` — diffuse vers plusieurs services à la fois
///   (utilisé pour refléter le trafic Signoz dans la console en debug).
///
/// Le contrat est volontairement minuscule : un seul puits asynchrone. Les
/// ergonomies de plus haut niveau (`info`, `error`, attributs de contexte
/// automatiques…) vivent dans la couche application
/// (`LoggerApplicationService`) pour que le port reste stable.
///
/// `attributes` sont des paires clé/valeur arbitraires attachées à
/// l'enregistrement. Les adaptateurs les sérialisent selon leur format
/// cible (OTLP pour Signoz, lignes `clé=valeur` pour la console). Les
/// valeurs doivent être des primitives sérialisables en JSON — `String`,
/// `num`, `bool` ou `null`. Tout le reste est converti via `toString()`.
///
/// Les implémentations NE DOIVENT PAS lever d'exception. Un logger qui
/// échoue doit se dégrader silencieusement (le reste de l'app ne doit pas
/// planter parce que la télémétrie est indisponible).
abstract interface class LoggerService {
  /// Enregistre une entrée de log.
  ///
  /// [message] est le résumé lisible. Court et stable (bon : `sync.failed` ;
  /// mauvais : `Could not sync xyz at 10:42`). Les données variables vont
  /// dans [attributes].
  ///
  /// [error] / [stack] sont optionnels et utilisés quand [level] vaut
  /// [LogLevel.error] (parfois [LogLevel.warn]) pour capturer le type
  /// d'exception et la trace de pile.
  Future<void> log(
    LogLevel level,
    String message, {
    Map<String, Object?> attributes,
    Object? error,
    StackTrace? stack,
  });

  /// Vide tout tampon en attente. Appelé à la mise en pause/destruction de
  /// l'app pour que les logs émis juste avant la mise en arrière-plan ne
  /// soient pas perdus. Sans effet pour les adaptateurs sans tampon.
  Future<void> flush();
}
