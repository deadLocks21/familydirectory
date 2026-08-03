import 'package:familydirectory/core/domain/model/device.dart';
import 'package:familydirectory/core/domain/model/otp_challenge.dart';
import 'package:familydirectory/core/domain/model/otp_code.dart';
import 'package:familydirectory/core/domain/model/phone_number.dart';
import 'package:familydirectory/core/domain/model/session.dart';

/// Port d'authentification (OTP/SMS → JWT). Implémentations : Dio + InMemory.
abstract interface class AuthRepository {
  /// Demande un code. Redemander, c'est rappeler cette même méthode : le serveur
  /// consomme le précédent et impose son délai (`ResendTooSoonException`).
  Future<OtpChallenge> requestOtp(PhoneNumber phone);
  Future<Session> verifyOtp(PhoneNumber phone, OtpCode code, Device device);
  Future<Session> confirmClaim(Session session); // POST /me/claim → fiche réclamée
  Future<void> logout(Session session); // supprime le device côté serveur

  // Suppression de compte (conformité stores) : retire le numéro de connexion
  // mais garde la fiche. Confirmée par OTP. Endpoints publics /account/delete/*.
  Future<OtpChallenge> requestAccountDeletionOtp(PhoneNumber phone);
  Future<void> confirmAccountDeletion(PhoneNumber phone, OtpCode code);
}
