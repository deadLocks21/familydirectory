// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app.providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Ce que dit la compilation : sans `API_BASE_URL` (--dart-define), il n'y a
/// aucun backend à joindre — l'app naît en mode démo. Provider à part pour
/// rester le seul point à surcharger dans les tests (« et si on était branché
/// sur l'API ? »).

@ProviderFor(compiledDemoMode)
final compiledDemoModeProvider = CompiledDemoModeProvider._();

/// Ce que dit la compilation : sans `API_BASE_URL` (--dart-define), il n'y a
/// aucun backend à joindre — l'app naît en mode démo. Provider à part pour
/// rester le seul point à surcharger dans les tests (« et si on était branché
/// sur l'API ? »).

final class CompiledDemoModeProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Ce que dit la compilation : sans `API_BASE_URL` (--dart-define), il n'y a
  /// aucun backend à joindre — l'app naît en mode démo. Provider à part pour
  /// rester le seul point à surcharger dans les tests (« et si on était branché
  /// sur l'API ? »).
  CompiledDemoModeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'compiledDemoModeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$compiledDemoModeHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return compiledDemoMode(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$compiledDemoModeHash() => r'd1e7b372e4e112f82a46a0b648afc75fa4b48f8f';

/// Le numéro qui ouvre le mode démo, et l'identité de l'ego pré-câblé.

@ProviderFor(demoPhone)
final demoPhoneProvider = DemoPhoneProvider._();

/// Le numéro qui ouvre le mode démo, et l'identité de l'ego pré-câblé.

final class DemoPhoneProvider
    extends $FunctionalProvider<String, String, String>
    with $Provider<String> {
  /// Le numéro qui ouvre le mode démo, et l'identité de l'ego pré-câblé.
  DemoPhoneProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'demoPhoneProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$demoPhoneHash();

  @$internal
  @override
  $ProviderElement<String> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String create(Ref ref) {
    return demoPhone(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$demoPhoneHash() => r'6d640fae624fe575a08602961920d7913b3e547b';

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

@ProviderFor(DemoMode)
final demoModeProvider = DemoModeProvider._();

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
final class DemoModeProvider extends $NotifierProvider<DemoMode, bool> {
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
  DemoModeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'demoModeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$demoModeHash();

  @$internal
  @override
  DemoMode create() => DemoMode();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$demoModeHash() => r'81f255602485201512c8e2114458267e57708c78';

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

abstract class _$DemoMode extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

@ProviderFor(apiBaseUrl)
final apiBaseUrlProvider = ApiBaseUrlProvider._();

final class ApiBaseUrlProvider
    extends $FunctionalProvider<String, String, String>
    with $Provider<String> {
  ApiBaseUrlProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'apiBaseUrlProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$apiBaseUrlHash();

  @$internal
  @override
  $ProviderElement<String> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String create(Ref ref) {
    return apiBaseUrl(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$apiBaseUrlHash() => r'a3018ec9fe5eb1201802a52ad83cfb1bf59895f7';

@ProviderFor(mapboxToken)
final mapboxTokenProvider = MapboxTokenProvider._();

final class MapboxTokenProvider
    extends $FunctionalProvider<String, String, String>
    with $Provider<String> {
  MapboxTokenProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mapboxTokenProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mapboxTokenHash();

  @$internal
  @override
  $ProviderElement<String> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String create(Ref ref) {
    return mapboxToken(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$mapboxTokenHash() => r'd8d3200fd6987f318abf249750d4f8833918cac8';

@ProviderFor(mapboxGeocoding)
final mapboxGeocodingProvider = MapboxGeocodingProvider._();

final class MapboxGeocodingProvider
    extends
        $FunctionalProvider<
          MapboxGeocodingService,
          MapboxGeocodingService,
          MapboxGeocodingService
        >
    with $Provider<MapboxGeocodingService> {
  MapboxGeocodingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mapboxGeocodingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mapboxGeocodingHash();

  @$internal
  @override
  $ProviderElement<MapboxGeocodingService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MapboxGeocodingService create(Ref ref) {
    return mapboxGeocoding(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MapboxGeocodingService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MapboxGeocodingService>(value),
    );
  }
}

String _$mapboxGeocodingHash() => r'8d35023349e48a1c1cfdcf095665b4cec0858cc8';

@ProviderFor(appVersion)
final appVersionProvider = AppVersionProvider._();

final class AppVersionProvider
    extends $FunctionalProvider<String, String, String>
    with $Provider<String> {
  AppVersionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appVersionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appVersionHash();

  @$internal
  @override
  $ProviderElement<String> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String create(Ref ref) {
    return appVersion(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$appVersionHash() => r'801ad672c87efb44b267a3e95beeea4415f1fd96';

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

@ProviderFor(unboundedImpersonationEnabled)
final unboundedImpersonationEnabledProvider =
    UnboundedImpersonationEnabledProvider._();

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

final class UnboundedImpersonationEnabledProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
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
  UnboundedImpersonationEnabledProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'unboundedImpersonationEnabledProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$unboundedImpersonationEnabledHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return unboundedImpersonationEnabled(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$unboundedImpersonationEnabledHash() =>
    r'21ee499718133dcdd727bc23fa35a74f4b1188dc';

/// Mode du super admin (normal ↔ super), piloté depuis Réglages (BRIEF §8.4).

@ProviderFor(AdminModeController)
final adminModeControllerProvider = AdminModeControllerProvider._();

/// Mode du super admin (normal ↔ super), piloté depuis Réglages (BRIEF §8.4).
final class AdminModeControllerProvider
    extends $NotifierProvider<AdminModeController, AdminMode> {
  /// Mode du super admin (normal ↔ super), piloté depuis Réglages (BRIEF §8.4).
  AdminModeControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminModeControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminModeControllerHash();

  @$internal
  @override
  AdminModeController create() => AdminModeController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdminMode value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdminMode>(value),
    );
  }
}

String _$adminModeControllerHash() =>
    r'8dde7a8d9de205ed31f439500fc8a615bd01cd0f';

/// Mode du super admin (normal ↔ super), piloté depuis Réglages (BRIEF §8.4).

abstract class _$AdminModeController extends $Notifier<AdminMode> {
  AdminMode build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AdminMode, AdminMode>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AdminMode, AdminMode>,
              AdminMode,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// Le bandeau qui rappelle au super admin que sa portée est bornée.
///
/// `keepAlive` pour que le renvoi survive à la navigation : le rouvrir à chaque
/// retour sur l'écran serait le vrai défaut. Il repart en revanche au
/// redémarrage de l'app — le rappel reste utile une fois par session, puisqu'il
/// explique les refus d'action hors voisinage.

@ProviderFor(AdminBannerDismissed)
final adminBannerDismissedProvider = AdminBannerDismissedProvider._();

/// Le bandeau qui rappelle au super admin que sa portée est bornée.
///
/// `keepAlive` pour que le renvoi survive à la navigation : le rouvrir à chaque
/// retour sur l'écran serait le vrai défaut. Il repart en revanche au
/// redémarrage de l'app — le rappel reste utile une fois par session, puisqu'il
/// explique les refus d'action hors voisinage.
final class AdminBannerDismissedProvider
    extends $NotifierProvider<AdminBannerDismissed, bool> {
  /// Le bandeau qui rappelle au super admin que sa portée est bornée.
  ///
  /// `keepAlive` pour que le renvoi survive à la navigation : le rouvrir à chaque
  /// retour sur l'écran serait le vrai défaut. Il repart en revanche au
  /// redémarrage de l'app — le rappel reste utile une fois par session, puisqu'il
  /// explique les refus d'action hors voisinage.
  AdminBannerDismissedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminBannerDismissedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminBannerDismissedHash();

  @$internal
  @override
  AdminBannerDismissed create() => AdminBannerDismissed();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$adminBannerDismissedHash() =>
    r'04e6a3c4d264d6395c2b5348077495aea1fdb71e';

/// Le bandeau qui rappelle au super admin que sa portée est bornée.
///
/// `keepAlive` pour que le renvoi survive à la navigation : le rouvrir à chaque
/// retour sur l'écran serait le vrai défaut. Il repart en revanche au
/// redémarrage de l'app — le rappel reste utile une fois par session, puisqu'il
/// explique les refus d'action hors voisinage.

abstract class _$AdminBannerDismissed extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
