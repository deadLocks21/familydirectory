import 'package:family_directory/core/domain/services/connectivity.service.dart';
import 'package:family_directory/infrastructure/connectivity/connectivity_plus.service.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'connectivity.providers.g.dart';

@Riverpod(keepAlive: true)
ConnectivityService connectivityService(Ref ref) {
  if (kIsWeb) return const AlwaysOnlineConnectivityService();
  final service = ConnectivityPlusService();
  ref.onDispose(service.dispose);
  return service;
}

@Riverpod(keepAlive: true)
Stream<bool> connectivityStatus(Ref ref) => ref.watch(connectivityServiceProvider).watch();
