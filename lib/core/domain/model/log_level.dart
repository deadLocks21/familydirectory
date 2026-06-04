/// Sévérité d'un enregistrement de log.
///
/// Aligné sur l'échelle `SeverityNumber` d'OpenTelemetry utilisée par
/// Signoz, pour que l'adaptateur d'infrastructure n'ait pas à inventer sa
/// propre traduction :
///
/// | Niveau  | OTel severityNumber | OTel severityText |
/// |---------|--------------------:|-------------------|
/// | debug   | 5                   | DEBUG             |
/// | info    | 9                   | INFO              |
/// | warn    | 13                  | WARN              |
/// | error   | 17                  | ERROR             |
///
/// Volontairement court — Ma Tribu n'a pas besoin de la granularité
/// `trace`/`fatal`, et ajouter des niveaux plus tard reste non cassant.
enum LogLevel {
  debug(5, 'DEBUG'),
  info(9, 'INFO'),
  warn(13, 'WARN'),
  error(17, 'ERROR');

  const LogLevel(this.otelSeverityNumber, this.otelSeverityText);

  /// Sévérité numérique OpenTelemetry. Utilisée par l'exporteur OTLP.
  final int otelSeverityNumber;

  /// Sévérité textuelle OpenTelemetry. Affichée telle quelle dans Signoz.
  final String otelSeverityText;
}
