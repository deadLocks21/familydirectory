/// Enveloppe d'erreur API typée `{ error: { code } }`. L'infrastructure mappe les
/// erreurs Dio en `ApiException`, jamais exposée comme `DioException` à l'UI.
class ApiException implements Exception {
  final String code;
  final int? status;
  final String message;

  const ApiException({required this.code, this.status, required this.message});

  bool get isForbidden => code == 'forbidden' || status == 403;
  bool get isNotFound => code == 'not_found' || status == 404;
  bool get isOffline => code == 'offline';

  factory ApiException.offline() =>
      const ApiException(code: 'offline', message: 'Hors connexion — action impossible.');

  static String messageForCode(String code) => switch (code) {
    'forbidden' => 'Tu n’as pas le droit de faire ça.',
    'phone_already_used' => 'Ce numéro est déjà utilisé.',
    'invalid_phone_format' => 'Numéro de téléphone invalide.',
    'link_exists' => 'Ce lien existe déjà.',
    'invalid_link' => 'Lien impossible (boucle ou doublon).',
    'geocode_failed' => 'Adresse introuvable. Vérifie-la.',
    'already_claimed' => 'Cette fiche est déjà réclamée.',
    'not_found' => 'Introuvable.',
    _ => 'Une erreur est survenue. Réessaie.',
  };

  @override
  String toString() => message;
}
