import 'package:familydirectory/core/domain/model/log_level.dart';
import 'package:familydirectory/core/domain/services/logger.service.dart';
import 'package:flutter/foundation.dart';

/// [LoggerService] qui affiche dans la console via [debugPrint].
///
/// Utilisé :
/// - Dans tout build non-release comme puits principal.
/// - Comme une branche de [CompositeLoggerService] pour que le développeur
///   voie dans sa console exactement ce qui est expédié vers Signoz
///   (calibration).
///
/// [debugPrint] est employé à dessein plutôt que `dart:developer log()` :
/// c'est le canal qui remonte réellement dans le terminal `flutter run` et
/// dans `adb logcat`. Le throttling de [debugPrint] évite aussi que logcat
/// ne perde des lignes sous charge.
///
/// La sortie tient sur une ligne par enregistrement : `LEVEL message k=v k=v`
/// suivie d'une trace de pile si présente. Léger et grep-friendly.
///
/// Sans tampon — `flush()` est sans effet.
class ConsoleLoggerService implements LoggerService {
  /// Préfixe optionnel ajouté au message. Utile pour distinguer les
  /// enregistrements qui partent *aussi* vers Signoz quand ce service est
  /// enveloppé dans un [CompositeLoggerService] (ex. `[→signoz]`).
  final String? prefix;

  const ConsoleLoggerService({this.prefix});

  @override
  Future<void> log(
    LogLevel level,
    String message, {
    Map<String, Object?> attributes = const {},
    Object? error,
    StackTrace? stack,
  }) async {
    final buf = StringBuffer();
    if (prefix != null) buf.write('$prefix ');
    // Le niveau fait partie du texte puisque debugPrint n'a pas de paramètre
    // de sévérité.
    buf.write('${level.otelSeverityText} ');
    buf.write(message);
    if (attributes.isNotEmpty) {
      buf.write(' ');
      buf.writeAll(
        attributes.entries.map((e) => '${e.key}=${_format(e.value)}'),
        ' ',
      );
    }
    if (error != null) buf.write(' error=${_format(error)}');
    debugPrint(buf.toString());
    if (stack != null) debugPrint(stack.toString());
  }

  @override
  Future<void> flush() async {}

  String _format(Object? v) {
    if (v == null) return 'null';
    if (v is String) {
      // Ne met des guillemets que si la valeur contient des espaces, sinon la
      // ligne reste maximalement grep-friendly.
      return v.contains(RegExp(r'\s')) ? '"$v"' : v;
    }
    return v.toString();
  }
}
