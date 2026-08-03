import 'package:familydirectory/core/domain/model/phone_number.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/core/domain/model/session.dart';

/// Machine à états de session scellée (ARCHITECTURE §8.1).
/// Anonymous → OtpRequested → (Claiming | Authenticated).
sealed class SessionState {
  const SessionState();
}

/// État transitoire au démarrage, le temps de restaurer la session.
class SessionRestoring extends SessionState {
  const SessionRestoring();
}

/// Aucun token : saisie du numéro.
class Anonymous extends SessionState {
  const Anonymous();
}

/// OTP demandé, en attente du code (volatile, non persisté).
class OtpRequested extends SessionState {
  final PhoneNumber phone;
  final DateTime expiresAt;

  /// À partir de quand on peut redemander un code (BRIEF §6.1). Heure **locale**,
  /// calculée à la réception de la réponse : c'est la même horloge qui pose
  /// l'échéance et qui la lit, donc le décompte reste juste.
  final DateTime resendAvailableAt;

  const OtpRequested({
    required this.phone,
    required this.expiresAt,
    required this.resendAvailableAt,
  });
}

/// Code vérifié mais fiche non encore réclamée → écran « Tu es bien Prénom Nom ? ».
class Claiming extends SessionState {
  final Session session;
  SelfPerson get candidate => session.person;
  const Claiming(this.session);
}

/// JWT + device en place, fiche réclamée : état nominal.
class Authenticated extends SessionState {
  final Session session;
  const Authenticated(this.session);
}
