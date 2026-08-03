import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/infrastructure/geocoding/mapbox_geocoding.service.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory_backend.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app.providers.g.dart';

/// Ce que dit la compilation : sans `API_BASE_URL` (--dart-define), il n'y a
/// aucun backend à joindre — l'app naît en mode démo. Provider à part pour
/// rester le seul point à surcharger dans les tests (« et si on était branché
/// sur l'API ? »).
@Riverpod(keepAlive: true)
bool compiledDemoMode(Ref ref) =>
    const String.fromEnvironment('API_BASE_URL').isEmpty;

/// Le numéro qui ouvre le mode démo, et l'identité de l'ego pré-câblé.
@Riverpod(keepAlive: true)
String demoPhone(Ref ref) => InMemoryBackend.demoPhone;

/// Mode démo : les jumeaux `InMemory*` plutôt que Dio, sur **toute** l'app.
///
/// Deux portes d'entrée :
/// - **la compilation** — pas d'`API_BASE_URL`, donc rien à joindre ;
/// - **la saisie du numéro de démonstration** sur l'écran de connexion, y
///   compris dans un build branché sur l'API (cf. `SessionController.requestOtp`).
///   C'est le compte des relecteurs Apple et Google : une famille figée, aucun
///   SMS, aucune écriture dans la vraie base — donc une revue prévisible.
///
/// La bascule ne se persiste nulle part : elle meurt à la déconnexion (`reset`)
/// comme au redémarrage, et `InMemorySessionStore` avec elle.
@Riverpod(keepAlive: true)
class DemoMode extends _$DemoMode {
  @override
  bool build() => ref.watch(compiledDemoModeProvider);

  /// Bascule toute l'app en mémoire. Sans effet si elle y est déjà.
  void enable() => state = true;

  /// Rend l'app à ce que dit la compilation — donc au vrai backend, sauf build démo.
  void reset() => ref.invalidateSelf();
}

@Riverpod(keepAlive: true)
String apiBaseUrl(Ref ref) =>
    const String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:3000');

@Riverpod(keepAlive: true)
String mapboxToken(Ref ref) => const String.fromEnvironment('MAPBOX_TOKEN');

@Riverpod(keepAlive: true)
MapboxGeocodingService mapboxGeocoding(Ref ref) =>
    MapboxGeocodingService(ref.watch(mapboxTokenProvider));

@Riverpod(keepAlive: true)
String appVersion(Ref ref) =>
    const String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0');

/// Observation **sans borne** — n'importe qui, dans n'importe quelle famille
/// (BRIEF §10.4). Outil de mise au point, et le seul endroit de l'app où
/// l'étanchéité entre familles (§10.5) cède.
///
/// Deux verrous qui doivent tomber ensemble, et qu'on ne peut pas confondre :
/// - **ici, à la compilation** — `--dart-define=IMPERSONATE_ANYONE=true`, et
///   uniquement en debug : un binaire de release compilé par mégarde avec le
///   define n'ouvre rien, donc rien ne part vers les stores par accident ;
/// - **côté serveur** — la colonne `can_impersonate_anyone` de la fiche, qui ne
///   s'accorde qu'en ligne de commande (`bun run person:set-impersonation`).
///
/// Ce provider ne fait tomber que le premier. Un build de debug ne se donne
/// donc aucun droit : sans le second, l'API répond 403 comme pour tout le monde.
@Riverpod(keepAlive: true)
bool unboundedImpersonationEnabled(Ref ref) =>
    kDebugMode && const bool.fromEnvironment('IMPERSONATE_ANYONE');

/// Mode du super admin (normal ↔ super), piloté depuis Réglages (BRIEF §8.4).
@Riverpod(keepAlive: true)
class AdminModeController extends _$AdminModeController {
  @override
  AdminMode build() => AdminMode.normal;

  void toggle() =>
      state = state == AdminMode.normal ? AdminMode.superView : AdminMode.normal;
}

/// Le bandeau qui rappelle au super admin que sa portée est bornée.
///
/// `keepAlive` pour que le renvoi survive à la navigation : le rouvrir à chaque
/// retour sur l'écran serait le vrai défaut. Il repart en revanche au
/// redémarrage de l'app — le rappel reste utile une fois par session, puisqu'il
/// explique les refus d'action hors voisinage.
@Riverpod(keepAlive: true)
class AdminBannerDismissed extends _$AdminBannerDismissed {
  @override
  bool build() => false;

  void dismiss() => state = true;
}
