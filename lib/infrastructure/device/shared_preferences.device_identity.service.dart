import 'package:familydirectory/core/domain/services/device_identity.service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Persiste l'id d'appareil dans `SharedPreferences`, à côté du reste des
/// réglages de l'app.
///
/// La valeur survit aux redémarrages mais est effacée à la désinstallation —
/// la sémantique voulue pour un identifiant par installation.
class SharedPreferencesDeviceIdentityService implements DeviceIdentityService {
  static const String _key = 'device_id';

  const SharedPreferencesDeviceIdentityService();

  @override
  Future<String> getDeviceId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = prefs.getString(_key);
      if (existing != null && existing.isNotEmpty) return existing;
      final id = const Uuid().v4();
      await prefs.setString(_key, id);
      return id;
    } catch (_) {
      // Stockage indisponible : renvoie un id éphémère pour que le logging
      // continue à fonctionner. Non persisté — le prochain lancement
      // réessaiera le stockage.
      return const Uuid().v4();
    }
  }
}
