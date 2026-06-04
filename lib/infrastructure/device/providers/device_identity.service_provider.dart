import 'package:familydirectory/core/domain/services/device_identity.service.dart';
import 'package:familydirectory/infrastructure/device/in_memory.device_identity.service.dart';
import 'package:familydirectory/infrastructure/device/shared_preferences.device_identity.service.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'device_identity.service_provider.g.dart';

/// Provider du service d'identité d'appareil. Utilise `SharedPreferences`
/// hors web, en mémoire sur le web.
@Riverpod(keepAlive: true)
DeviceIdentityService deviceIdentityService(Ref ref) {
  if (kIsWeb) {
    return InMemoryDeviceIdentityService();
  }
  return const SharedPreferencesDeviceIdentityService();
}
