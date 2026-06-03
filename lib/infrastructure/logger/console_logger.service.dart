import 'dart:convert';

import 'package:family_directory/core/domain/services/logger.service.dart';
import 'package:flutter/foundation.dart';

/// Logger console : JSON en debug, silencieux en release pour les infos.
class ConsoleLoggerService implements LoggerService {
  const ConsoleLoggerService();

  void _emit(String level, String event, Map<String, Object?> payload) {
    if (kReleaseMode && level == 'info') return;
    debugPrint(jsonEncode({'level': level, 'event': event, ...payload}));
  }

  @override
  void info(String event, {Map<String, Object?> attrs = const {}}) =>
      _emit('info', event, attrs);

  @override
  void warn(String event, {Object? error, StackTrace? stack}) =>
      _emit('warn', event, {if (error != null) 'error': error.toString()});

  @override
  void error(String event, {Object? error, StackTrace? stack}) =>
      _emit('error', event, {if (error != null) 'error': error.toString()});
}
