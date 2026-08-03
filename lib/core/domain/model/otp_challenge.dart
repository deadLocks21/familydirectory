/// Ce que le serveur répond à une demande de code : jusqu'à quand le code vaut,
/// et dans combien de temps on pourra en redemander un (BRIEF §6.1).
class OtpChallenge {
  /// Fin de validité du code, telle que datée par le serveur.
  final DateTime expiresAt;

  /// Délai avant de pouvoir redemander un code. Une **durée**, pas une date : le
  /// décompte part de la réception de la réponse, donc une horloge de téléphone
  /// mal réglée ne peut ni le raccourcir ni l'allonger.
  final Duration resendAfter;

  const OtpChallenge({required this.expiresAt, required this.resendAfter});

  /// Le délai que sert l'API. L'app ne le décide pas : elle le recopie ici pour
  /// deux cas où la réponse ne le porte pas — un serveur plus ancien que l'app
  /// (mieux vaut retenir le bouton une minute que le laisser cliquer pour un 429)
  /// et la démo hors ligne, qui doit montrer le même décompte.
  static const defaultResendAfter = Duration(seconds: 60);

  factory OtpChallenge.fromJson(Map<String, dynamic> json) => OtpChallenge(
    expiresAt: DateTime.parse(json['expires_at'] as String),
    resendAfter: switch (json['resend_after']) {
      final num seconds => Duration(seconds: seconds.round()),
      _ => defaultResendAfter,
    },
  );

  /// Échéance locale du renvoi, comptée depuis maintenant.
  DateTime resendAvailableAt() => DateTime.now().add(resendAfter);
}
