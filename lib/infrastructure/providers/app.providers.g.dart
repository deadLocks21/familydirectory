// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app.providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Mode démo : actif quand aucune `API_BASE_URL` n'est fournie (--dart-define).
/// Sélectionne les jumeaux `InMemory*` plutôt que Dio.

@ProviderFor(demoMode)
final demoModeProvider = DemoModeProvider._();

/// Mode démo : actif quand aucune `API_BASE_URL` n'est fournie (--dart-define).
/// Sélectionne les jumeaux `InMemory*` plutôt que Dio.

final class DemoModeProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Mode démo : actif quand aucune `API_BASE_URL` n'est fournie (--dart-define).
  /// Sélectionne les jumeaux `InMemory*` plutôt que Dio.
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
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return demoMode(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$demoModeHash() => r'8f052dad7d46508ac06b48cf2cd8c207fdfeb46c';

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
