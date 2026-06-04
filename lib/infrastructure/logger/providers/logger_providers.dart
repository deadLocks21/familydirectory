import 'dart:io' show Platform;

import 'package:familydirectory/core/application/services/logger_application.service.dart';
import 'package:familydirectory/core/domain/services/logger.service.dart';
import 'package:familydirectory/infrastructure/logger/composite.logger.service.dart';
import 'package:familydirectory/infrastructure/logger/console.logger.service.dart';
import 'package:familydirectory/infrastructure/logger/log_context.dart';
import 'package:familydirectory/infrastructure/logger/signoz.logger.service.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

part 'logger_providers.g.dart';

/// Endpoint OTLP HTTP Signoz défini à la compilation, ex.
/// `https://ingest.eu.signoz.cloud:443/v1/logs`. Vide → Signoz désactivé.
///
/// Passer via :
/// `flutter run --dart-define=SIGNOZ_INGEST_URL=https://…/v1/logs`
const String _kSignozEndpoint = String.fromEnvironment('SIGNOZ_INGEST_URL');

/// Clé d'ingestion Signoz Cloud, définie à la compilation. Envoyée comme
/// `signoz-access-token`. Laisser vide pour un self-hosted sans auth.
const String _kSignozKey = String.fromEnvironment('SIGNOZ_INGESTION_KEY');

/// Surcharge optionnelle de l'attribut de ressource `deployment.environment`.
/// Défaut : `production` en release, `development` sinon.
const String _kEnvOverride = String.fromEnvironment('SIGNOZ_ENV');

/// Version de l'app exposée comme attribut de ressource `service.version`.
/// La CI peut injecter la vraie valeur via
/// `--dart-define=APP_VERSION=$VERSION+$BUILD_NUMBER`. Défaut à une sentinelle
/// pour que les builds locaux non configurés soient évidents dans Signoz.
const String _kAppVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: 'dev',
);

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
@Riverpod(keepAlive: true)
LoggerService loggerService(Ref ref) {
  final hasSignoz = _kSignozEndpoint.isNotEmpty;

  final console = ConsoleLoggerService(
    prefix: hasSignoz && !kReleaseMode ? '[→signoz]' : null,
  );

  if (!hasSignoz) {
    return console;
  }

  final signoz = SignozLoggerService(
    endpoint: _kSignozEndpoint,
    ingestionKey: _kSignozKey.isEmpty ? null : _kSignozKey,
    resourceAttributes: _resourceAttributes(),
  );
  ref.onDispose(signoz.dispose);

  if (kReleaseMode) {
    return signoz;
  }
  // Build debug avec Signoz câblé : reflète vers la console pour calibration.
  return CompositeLoggerService([console, signoz]);
}

/// Contexte de log mutable pour toute l'app. Un [LogContext.sessionId] par
/// lancement ; [LogContext.deviceId] est renseigné au démarrage une fois la
/// lecture du stockage résolue (voir `main`). `keepAlive` pour que l'id de
/// session reste stable.
@Riverpod(keepAlive: true)
LogContext logContext(Ref ref) {
  return LogContext(sessionId: const Uuid().v4());
}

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
@Riverpod(keepAlive: true)
LoggerApplicationService logger(Ref ref) {
  return LoggerApplicationService(
    ref.watch(loggerServiceProvider),
    resolveContext: () => ref.read(logContextProvider).toAttributes(),
  );
}

Map<String, Object?> _resourceAttributes() {
  String env;
  if (_kEnvOverride.isNotEmpty) {
    env = _kEnvOverride;
  } else {
    env = kReleaseMode ? 'production' : 'development';
  }
  return {
    'service.name': 'family-directory',
    'service.version': _kAppVersion,
    'deployment.environment': env,
    'os.type': _osType(),
    'container.name': 'family-directory-flutter',
    'host.name': 'fr.dtfh.familydirectory',
  };
}

String _osType() {
  // `Platform` est indisponible sur le web ; garde le catch défensivement au
  // cas où la cible web serait activée.
  try {
    return Platform.operatingSystem;
  } catch (_) {
    return 'unknown';
  }
}
