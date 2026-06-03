import 'package:family_directory/core/domain/model/device.dart';
import 'package:family_directory/core/domain/model/session.dart';

/// Persistance du JWT + device (SharedPreferences). Le port reste abstrait pour
/// permettre un durcissement futur (flutter_secure_storage) sans toucher au reste.
abstract interface class SessionStore {
  Future<Session?> read();
  Future<void> write(Session session);
  Future<void> clear(); // logout : efface le JWT, garde le device id
  Future<Device> readOrCreateDevice(); // device id stable, généré une fois
}
