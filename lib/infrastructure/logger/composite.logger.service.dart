import 'package:familydirectory/core/domain/model/log_level.dart';
import 'package:familydirectory/core/domain/services/logger.service.dart';

/// Diffuse chaque enregistrement vers une liste de [LoggerService].
///
/// Cas d'usage principal : en build debug avec une clé Signoz configurée,
/// envelopper à la fois le [ConsoleLoggerService] et le [SignozLoggerService]
/// pour que le développeur voie dans sa console *exactement* ce qui est
/// expédié sur le réseau. Supprime l'écart entre « ce que je vois en local »
/// et « ce qui atterrit dans Signoz ».
///
/// Les appels aux enfants sont séquentiels (`await` chacun) — le volume est
/// assez faible pour qu'un fan-out parallèle soit prématuré, et le séquentiel
/// rend l'ordre déterministe dans la console.
///
/// Si un enfant lève une exception (ce qu'il ne devrait pas selon le contrat
/// [LoggerService], mais défensivement), l'erreur est avalée pour qu'un
/// adaptateur fautif ne fasse pas tomber les autres.
class CompositeLoggerService implements LoggerService {
  final List<LoggerService> _children;

  CompositeLoggerService(List<LoggerService> children)
    : assert(
        children.isNotEmpty,
        'CompositeLoggerService needs at least one child',
      ),
      _children = List.unmodifiable(children);

  @override
  Future<void> log(
    LogLevel level,
    String message, {
    Map<String, Object?> attributes = const {},
    Object? error,
    StackTrace? stack,
  }) async {
    for (final child in _children) {
      try {
        await child.log(
          level,
          message,
          attributes: attributes,
          error: error,
          stack: stack,
        );
      } catch (_) {
        // Avalé — un mauvais adaptateur ne doit pas museler les autres.
      }
    }
  }

  @override
  Future<void> flush() async {
    for (final child in _children) {
      try {
        await child.flush();
      } catch (_) {
        // Voir ci-dessus.
      }
    }
  }
}
