/// Fournit un identifiant d'appareil stable par installation.
///
/// L'id est généré une fois au premier lancement puis persisté, pour que
/// chaque enregistrement de log émis depuis la même installation porte le
/// même `device.id`. C'est l'ancre qui répond à « quel appareil a rencontré
/// ce problème ? » lors du tri des logs dans Signoz.
abstract interface class DeviceIdentityService {
  /// Renvoie l'id d'appareil persisté, en en générant et stockant un au
  /// premier appel. NE DOIT PAS lever d'exception — un échec de lecture du
  /// stockage retombe sur un id éphémère (non persisté) plutôt que de
  /// planter l'appelant.
  Future<String> getDeviceId();
}
