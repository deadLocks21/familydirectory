import 'package:familydirectory/core/domain/model/device.dart';
import 'package:familydirectory/core/domain/model/otp_code.dart';
import 'package:familydirectory/core/domain/model/phone_number.dart';
import 'package:familydirectory/core/domain/model/session.dart';

/// Port d'authentification (OTP/SMS → JWT). Implémentations : Dio + InMemory.
abstract interface class AuthRepository {
  Future<DateTime> requestOtp(PhoneNumber phone); // → expiresAt
  Future<Session> verifyOtp(PhoneNumber phone, OtpCode code, Device device);
  Future<Session> confirmClaim(Session session); // POST /me/claim → fiche réclamée
  Future<void> logout(Session session); // supprime le device côté serveur

  // Suppression de compte (conformité stores) : retire le numéro de connexion
  // mais garde la fiche. Confirmée par OTP. Endpoints publics /account/delete/*.
  Future<DateTime> requestAccountDeletionOtp(PhoneNumber phone); // → expiresAt
  Future<void> confirmAccountDeletion(PhoneNumber phone, OtpCode code);
}
