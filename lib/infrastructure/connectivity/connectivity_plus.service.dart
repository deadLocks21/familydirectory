import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:family_directory/core/domain/services/connectivity.service.dart';
import 'package:flutter/services.dart';

/// Implémentation connectivity_plus (modèle motorz). Émet l'état courant puis les
/// changements.
class ConnectivityPlusService implements ConnectivityService {
  final Connectivity _connectivity;
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _online = true;

  ConnectivityPlusService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity() {
    try {
      _subscription = _connectivity.onConnectivityChanged.listen(_handle, onError: (_) {});
    } on MissingPluginException {
      // Pas de plugin natif → on reste en ligne.
    } catch (_) {}
    unawaited(_hydrate());
  }

  Future<void> _hydrate() async {
    try {
      _handle(await _connectivity.checkConnectivity());
    } catch (_) {}
  }

  @override
  bool get isOnline => _online;

  @override
  Stream<bool> watch() async* {
    yield _online;
    yield* _controller.stream;
  }

  void _handle(List<ConnectivityResult> results) {
    final next = results.any((r) => r != ConnectivityResult.none);
    if (next == _online) return;
    _online = next;
    if (!_controller.isClosed) _controller.add(next);
  }

  void dispose() {
    _subscription?.cancel();
    _controller.close();
  }
}

/// Toujours en ligne (web / tests).
class AlwaysOnlineConnectivityService implements ConnectivityService {
  const AlwaysOnlineConnectivityService();
  @override
  bool get isOnline => true;
  @override
  Stream<bool> watch() async* {
    yield true;
  }
}
