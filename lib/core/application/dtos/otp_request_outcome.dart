/// Ce que l'UI retient d'une demande de code, hors machine à états de session :
/// le message d'erreur s'il y en a un, et l'échéance du renvoi.
///
/// La connexion (§6.1) n'en a pas besoin — son échéance vit dans `OtpRequested`,
/// que l'écran observe déjà. La suppression de compte, elle, n'a pas d'état de
/// session à porter : c'est par ce DTO que son écran apprend quand le bouton
/// « Renvoyer un code » redevient cliquable.
class OtpRequestOutcome {
  /// Message affichable, ou null si le code est parti.
  final String? error;

  /// Heure locale à partir de laquelle redemander un code est permis. Renseignée
  /// aussi bien au succès (le délai démarre) qu'au refus de délai (il court encore).
  final DateTime? resendAvailableAt;

  const OtpRequestOutcome({this.error, this.resendAvailableAt});

  bool get ok => error == null;
}
