import 'package:family_directory/core/domain/model/device.dart';
import 'package:family_directory/core/domain/model/otp_code.dart';
import 'package:family_directory/core/domain/model/phone_number.dart';
import 'package:family_directory/core/domain/model/session.dart';

/// Port d'authentification (OTP/SMS → JWT). Implémentations : Dio + InMemory.
abstract interface class AuthRepository {
  Future<DateTime> requestOtp(PhoneNumber phone); // → expiresAt
  Future<Session> verifyOtp(PhoneNumber phone, OtpCode code, Device device);
  Future<Session> confirmClaim(Session session); // POST /me/claim → fiche réclamée
  Future<void> logout(Session session); // supprime le device côté serveur
}
