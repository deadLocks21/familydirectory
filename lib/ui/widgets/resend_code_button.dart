import 'dart:async';

import 'package:flutter/material.dart';

/// Bouton « Renvoyer le code », muet tant que le délai n'est pas écoulé (BRIEF §6.1).
///
/// Il **dit** l'attente au lieu de la subir : plutôt qu'un bouton cliquable qui
/// reviendrait avec un 429, un libellé qui décompte. L'échéance est une heure
/// locale, posée à la réception de la réponse du serveur — l'écran appelant la
/// tient, ce widget ne fait que la regarder passer.
class ResendCodeButton extends StatefulWidget {
  const ResendCodeButton({
    super.key,
    required this.availableAt,
    required this.onResend,
    this.label = 'Renvoyer le code',
    this.enabled = true,
  });

  /// Heure locale à partir de laquelle le renvoi est permis. Null → cliquable.
  final DateTime? availableAt;

  final VoidCallback onResend;

  final String label;

  /// Laissé à l'appelant pour neutraliser le bouton pendant une requête en vol.
  final bool enabled;

  @override
  State<ResendCodeButton> createState() => _ResendCodeButtonState();
}

class _ResendCodeButtonState extends State<ResendCodeButton> {
  Timer? _ticker;
  int _secondsLeft = 0;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(ResendCodeButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Une nouvelle échéance (code renvoyé, ou refus qui recale l'attente) relance
    // le décompte depuis sa valeur du moment.
    if (oldWidget.availableAt != widget.availableAt) _sync();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _sync() {
    _ticker?.cancel();
    _secondsLeft = _remaining();
    if (_secondsLeft == 0) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      final left = _remaining();
      if (left == 0) timer.cancel();
      setState(() => _secondsLeft = left);
    });
  }

  /// Secondes restantes, arrondies au supérieur : à la seconde 59,4 il reste
  /// « 60 s » à afficher, pas 59 — le décompte doit partir du délai annoncé.
  int _remaining() {
    final at = widget.availableAt;
    if (at == null) return 0;
    final left = at.difference(DateTime.now());
    return left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil();
  }

  @override
  Widget build(BuildContext context) {
    final waiting = _secondsLeft > 0;
    return TextButton(
      onPressed: widget.enabled && !waiting ? widget.onResend : null,
      child: Text(waiting ? '${widget.label} ($_secondsLeft s)' : widget.label),
    );
  }
}
