import 'package:familydirectory/core/domain/model/log_level.dart';
import 'package:familydirectory/core/domain/services/logger.service.dart';

/// Façade ergonomique au-dessus d'un [LoggerService].
///
/// Deux raisons d'exister plutôt que d'utiliser [LoggerService]
/// directement :
///
/// 1. **Sucre syntaxique** — `logger.info('foo')` se lit mieux que
///    `logger.log(LogLevel.info, 'foo')`, et garde le code des usecases
///    propre.
/// 2. **Propagation de contexte** — chaque enregistrement émis est enrichi
///    d'un sac d'attributs contextuels fusionné avec ce que fournit
///    l'appelant. Les sites d'appel ne portent que des clés métier ; le
///    contexte transverse est centralisé ici.
///
/// ## Trois couches de contexte
///
/// À l'émission, les attributs sont fusionnés dans cet ordre (les couches
/// suivantes l'emportent en cas de collision de clé) :
///
/// 1. **Contexte dynamique** — produit par [resolveContext], rappelé à
///    chaque émission pour que l'instance logger reste stable à travers les
///    transitions d'état (la couche application reste sans Riverpod).
/// 2. **Contexte statique** — attaché via [withContext], pour cadrer tous
///    les logs d'une unité de travail.
/// 3. **Attributs du site d'appel** — ce que passe l'appelant. Les plus
///    spécifiques, l'emportent toujours.
class LoggerApplicationService {
  final LoggerService _logger;
  final Map<String, Object?> _staticContext;
  final Map<String, Object?> Function()? _resolveContext;

  const LoggerApplicationService(
    this._logger, {
    Map<String, Object?> context = const {},
    Map<String, Object?> Function()? resolveContext,
  }) : _staticContext = context,
       _resolveContext = resolveContext;

  /// Renvoie une nouvelle façade qui ajoute [extra] au contexte statique
  /// courant. Le [resolveContext] dynamique est préservé tel quel.
  LoggerApplicationService withContext(Map<String, Object?> extra) {
    if (extra.isEmpty) return this;
    return LoggerApplicationService(
      _logger,
      context: {..._staticContext, ...extra},
      resolveContext: _resolveContext,
    );
  }

  Future<void> debug(String message, {Map<String, Object?> attrs = const {}}) =>
      _emit(LogLevel.debug, message, attrs: attrs);

  Future<void> info(String message, {Map<String, Object?> attrs = const {}}) =>
      _emit(LogLevel.info, message, attrs: attrs);

  Future<void> warn(
    String message, {
    Map<String, Object?> attrs = const {},
    Object? error,
    StackTrace? stack,
  }) => _emit(LogLevel.warn, message, attrs: attrs, error: error, stack: stack);

  Future<void> error(
    String message, {
    Map<String, Object?> attrs = const {},
    Object? error,
    StackTrace? stack,
  }) =>
      _emit(LogLevel.error, message, attrs: attrs, error: error, stack: stack);

  /// Vide le service sous-jacent. À appeler depuis les hooks de cycle de vie
  /// (pause / destruction) pour que le tampon en vol soit expédié avant que
  /// l'OS ne suspende le processus.
  Future<void> flush() => _logger.flush();

  Future<void> _emit(
    LogLevel level,
    String message, {
    required Map<String, Object?> attrs,
    Object? error,
    StackTrace? stack,
  }) {
    // Les exceptions du resolver sont avalées : l'identité ne doit jamais
    // couler un log.
    Map<String, Object?> dynamic_;
    try {
      dynamic_ = _resolveContext?.call() ?? const {};
    } catch (_) {
      dynamic_ = const {};
    }
    final merged = (dynamic_.isEmpty && _staticContext.isEmpty && attrs.isEmpty)
        ? const <String, Object?>{}
        : <String, Object?>{...dynamic_, ..._staticContext, ...attrs};
    return _logger.log(
      level,
      message,
      attributes: merged,
      error: error,
      stack: stack,
    );
  }
}
