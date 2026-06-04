import 'package:familydirectory/core/domain/services/device_identity.service.dart';
import 'package:uuid/uuid.dart';

/// Id d'appareil en mémoire utilisé sur le web (pas de stockage sécurisé) et
/// dans les tests. Stable sur la durée de vie du processus, régénéré à
/// chaque lancement.
class InMemoryDeviceIdentityService implements DeviceIdentityService {
  String? _id;

  @override
  Future<String> getDeviceId() async => _id ??= const Uuid().v4();
}
