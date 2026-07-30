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

  /// Vrai quand l'action a été refusée parce qu'on observe la vue de quelqu'un
  /// d'autre — et non parce que les droits manquent (BRIEF §10.4).
  bool get isImpersonationReadOnly => code == 'impersonation_read_only';

  static String messageForCode(String code) => switch (code) {
    'forbidden' => 'Tu n’as pas le droit de faire ça.',
    // Distinct de `forbidden` : sans cette nuance, le super admin croirait à un
    // bug de droits au lieu de comprendre qu'il est en observation.
    'impersonation_read_only' =>
      'Tu observes la vue de quelqu’un d’autre : lecture seule. Quitte la vue pour agir.',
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
