/// Exceptions métier de l'authentification. L'infrastructure traduit les erreurs
/// HTTP en ces types ; l'UI n'attrape jamais de `DioException`.
sealed class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

class UnknownPhoneNumberException extends AuthException {
  const UnknownPhoneNumberException()
    : super('Ce numéro n’est pas dans la tribu. Demande à un proche de t’ajouter.');
}

class InvalidPhoneNumberException extends AuthException {
  InvalidPhoneNumberException(String input) : super('Numéro invalide : $input');
}

class InvalidOtpException extends AuthException {
  const InvalidOtpException() : super('Code incorrect.');
}

class OtpExpiredException extends AuthException {
  const OtpExpiredException() : super('Code expiré. Demande un nouveau code.');
}

class RateLimitedException extends AuthException {
  const RateLimitedException() : super('Trop de tentatives. Réessaie dans quelques minutes.');
}

/// Le plafond n'est pas atteint : c'est le délai de renvoi qui court encore. Le
/// serveur fait foi sur ce qu'il en reste, d'où le `retryAfter` — l'app s'y recale
/// plutôt que de faire confiance à son propre décompte.
class ResendTooSoonException extends AuthException {
  ResendTooSoonException(this.retryAfter)
    : super('Patiente encore ${retryAfter.inSeconds} s avant de redemander un code.');

  final Duration retryAfter;
}

class DeviceAlreadyRegisteredException extends AuthException {
  const DeviceAlreadyRegisteredException()
    : super('Cet appareil est déjà associé à un autre compte.');
}

class SmsFailedException extends AuthException {
  const SmsFailedException() : super('Envoi du SMS impossible. Réessaie.');
}

class AuthNetworkException extends AuthException {
  const AuthNetworkException() : super('Connexion au serveur impossible.');
}
