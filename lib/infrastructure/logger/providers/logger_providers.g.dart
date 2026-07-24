// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'logger_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// [LoggerService] unique pour toute l'app.
///
/// Logique de sélection :
///
/// | Mode    | SIGNOZ_INGEST_URL | Implémentation                          |
/// |---------|-------------------|-----------------------------------------|
/// | release | non               | [ConsoleLoggerService] (fail-safe)      |
/// | release | oui               | [SignozLoggerService] seul              |
/// | debug   | non               | [ConsoleLoggerService] seul             |
/// | debug   | oui               | [CompositeLoggerService] : console+signoz|
///
/// La branche debug+signoz est ce qui permet au développeur de voir dans sa
/// console exactement ce qui est expédié — voir la discussion « calibration »
/// dans la doc de [LoggerService].
///
/// `keepAlive` car l'adaptateur Signoz sous-jacent détient un timer
/// périodique + un client dio qu'il serait coûteux de relancer à la demande.

@ProviderFor(loggerService)
final loggerServiceProvider = LoggerServiceProvider._();

/// [LoggerService] unique pour toute l'app.
///
/// Logique de sélection :
///
/// | Mode    | SIGNOZ_INGEST_URL | Implémentation                          |
/// |---------|-------------------|-----------------------------------------|
/// | release | non               | [ConsoleLoggerService] (fail-safe)      |
/// | release | oui               | [SignozLoggerService] seul              |
/// | debug   | non               | [ConsoleLoggerService] seul             |
/// | debug   | oui               | [CompositeLoggerService] : console+signoz|
///
/// La branche debug+signoz est ce qui permet au développeur de voir dans sa
/// console exactement ce qui est expédié — voir la discussion « calibration »
/// dans la doc de [LoggerService].
///
/// `keepAlive` car l'adaptateur Signoz sous-jacent détient un timer
/// périodique + un client dio qu'il serait coûteux de relancer à la demande.

final class LoggerServiceProvider
    extends $FunctionalProvider<LoggerService, LoggerService, LoggerService>
    with $Provider<LoggerService> {
  /// [LoggerService] unique pour toute l'app.
  ///
  /// Logique de sélection :
  ///
  /// | Mode    | SIGNOZ_INGEST_URL | Implémentation                          |
  /// |---------|-------------------|-----------------------------------------|
  /// | release | non               | [ConsoleLoggerService] (fail-safe)      |
  /// | release | oui               | [SignozLoggerService] seul              |
  /// | debug   | non               | [ConsoleLoggerService] seul             |
  /// | debug   | oui               | [CompositeLoggerService] : console+signoz|
  ///
  /// La branche debug+signoz est ce qui permet au développeur de voir dans sa
  /// console exactement ce qui est expédié — voir la discussion « calibration »
  /// dans la doc de [LoggerService].
  ///
  /// `keepAlive` car l'adaptateur Signoz sous-jacent détient un timer
  /// périodique + un client dio qu'il serait coûteux de relancer à la demande.
  LoggerServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'loggerServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$loggerServiceHash();

  @$internal
  @override
  $ProviderElement<LoggerService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LoggerService create(Ref ref) {
    return loggerService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LoggerService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LoggerService>(value),
    );
  }
}

String _$loggerServiceHash() => r'd4776e190e5d6bf22bee8a513efc6e7be48c7fbd';

/// Contexte de log mutable pour toute l'app. Un [LogContext.sessionId] par
/// lancement ; [LogContext.deviceId] est renseigné au démarrage une fois la
/// lecture du stockage résolue (voir `main`). `keepAlive` pour que l'id de
/// session reste stable.

@ProviderFor(logContext)
final logContextProvider = LogContextProvider._();

/// Contexte de log mutable pour toute l'app. Un [LogContext.sessionId] par
/// lancement ; [LogContext.deviceId] est renseigné au démarrage une fois la
/// lecture du stockage résolue (voir `main`). `keepAlive` pour que l'id de
/// session reste stable.

final class LogContextProvider
    extends $FunctionalProvider<LogContext, LogContext, LogContext>
    with $Provider<LogContext> {
  /// Contexte de log mutable pour toute l'app. Un [LogContext.sessionId] par
  /// lancement ; [LogContext.deviceId] est renseigné au démarrage une fois la
  /// lecture du stockage résolue (voir `main`). `keepAlive` pour que l'id de
  /// session reste stable.
  LogContextProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'logContextProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$logContextHash();

  @$internal
  @override
  $ProviderElement<LogContext> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LogContext create(Ref ref) {
    return logContext(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LogContext value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LogContext>(value),
    );
  }
}

String _$logContextHash() => r'30d11395765000a6dec8a458da993bcbdbd1a254';

/// Façade ergonomique consommée par les usecases / l'UI / `main.dart`.
///
/// Le resolver de contexte dynamique lit [logContextProvider] via `ref.read`
/// — **pas** `ref.watch` — à chaque émission, pour que l'instance logger
/// reste stable tandis que chaque enregistrement porte les `session.id` /
/// `device.id` courants. La reconstruire détruirait le tampon de lot Signoz.
///
/// `service.version`, `os.type`, `deployment.environment` sont attachés une
/// fois par lot comme attributs de *ressource* OTLP (voir [loggerService]).
///
/// `keepAlive` pour que le tampon de lot Signoz sous-jacent reste vivant sur
/// toute la durée de vie de l'app plutôt que d'être détruit à la disposition.

@ProviderFor(logger)
final loggerProvider = LoggerProvider._();

/// Façade ergonomique consommée par les usecases / l'UI / `main.dart`.
///
/// Le resolver de contexte dynamique lit [logContextProvider] via `ref.read`
/// — **pas** `ref.watch` — à chaque émission, pour que l'instance logger
/// reste stable tandis que chaque enregistrement porte les `session.id` /
/// `device.id` courants. La reconstruire détruirait le tampon de lot Signoz.
///
/// `service.version`, `os.type`, `deployment.environment` sont attachés une
/// fois par lot comme attributs de *ressource* OTLP (voir [loggerService]).
///
/// `keepAlive` pour que le tampon de lot Signoz sous-jacent reste vivant sur
/// toute la durée de vie de l'app plutôt que d'être détruit à la disposition.

final class LoggerProvider
    extends
        $FunctionalProvider<
          LoggerApplicationService,
          LoggerApplicationService,
          LoggerApplicationService
        >
    with $Provider<LoggerApplicationService> {
  /// Façade ergonomique consommée par les usecases / l'UI / `main.dart`.
  ///
  /// Le resolver de contexte dynamique lit [logContextProvider] via `ref.read`
  /// — **pas** `ref.watch` — à chaque émission, pour que l'instance logger
  /// reste stable tandis que chaque enregistrement porte les `session.id` /
  /// `device.id` courants. La reconstruire détruirait le tampon de lot Signoz.
  ///
  /// `service.version`, `os.type`, `deployment.environment` sont attachés une
  /// fois par lot comme attributs de *ressource* OTLP (voir [loggerService]).
  ///
  /// `keepAlive` pour que le tampon de lot Signoz sous-jacent reste vivant sur
  /// toute la durée de vie de l'app plutôt que d'être détruit à la disposition.
  LoggerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'loggerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$loggerHash();

  @$internal
  @override
  $ProviderElement<LoggerApplicationService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  LoggerApplicationService create(Ref ref) {
    return logger(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LoggerApplicationService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LoggerApplicationService>(value),
    );
  }
}

String _$loggerHash() => r'67ee01fc07a27c9ee89ef2e3a8fbbc49c5ff4a12';
