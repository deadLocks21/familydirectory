// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth.providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Session **réelle** : celle obtenue par OTP, la seule persistée.

@ProviderFor(realSession)
final realSessionProvider = RealSessionProvider._();

/// Session **réelle** : celle obtenue par OTP, la seule persistée.

final class RealSessionProvider
    extends $FunctionalProvider<Session?, Session?, Session?>
    with $Provider<Session?> {
  /// Session **réelle** : celle obtenue par OTP, la seule persistée.
  RealSessionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'realSessionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$realSessionHash();

  @$internal
  @override
  $ProviderElement<Session?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Session? create(Ref ref) {
    return realSession(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Session? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Session?>(value),
    );
  }
}

String _$realSessionHash() => r'53fd807922760e58946be5421514213914a3ebce';

/// Session courante (pour l'intercepteur Dio). Null si non authentifié.
///
/// L'observation prend le pas sur la session réelle : c'est LE point de bascule
/// de toute l'app. Aucun dépôt, aucun écran n'a à connaître l'observation — ils
/// parlent tous au serveur avec le jeton servi ici, et reçoivent la vue de la
/// personne observée (BRIEF §10.4).

@ProviderFor(currentSession)
final currentSessionProvider = CurrentSessionProvider._();

/// Session courante (pour l'intercepteur Dio). Null si non authentifié.
///
/// L'observation prend le pas sur la session réelle : c'est LE point de bascule
/// de toute l'app. Aucun dépôt, aucun écran n'a à connaître l'observation — ils
/// parlent tous au serveur avec le jeton servi ici, et reçoivent la vue de la
/// personne observée (BRIEF §10.4).

final class CurrentSessionProvider
    extends $FunctionalProvider<Session?, Session?, Session?>
    with $Provider<Session?> {
  /// Session courante (pour l'intercepteur Dio). Null si non authentifié.
  ///
  /// L'observation prend le pas sur la session réelle : c'est LE point de bascule
  /// de toute l'app. Aucun dépôt, aucun écran n'a à connaître l'observation — ils
  /// parlent tous au serveur avec le jeton servi ici, et reçoivent la vue de la
  /// personne observée (BRIEF §10.4).
  CurrentSessionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentSessionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentSessionHash();

  @$internal
  @override
  $ProviderElement<Session?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Session? create(Ref ref) {
    return currentSession(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Session? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Session?>(value),
    );
  }
}

String _$currentSessionHash() => r'ee2529d041c100f12eb91e927a0c29ef5ee92fa2';

/// La personne dont on regarde l'app : la personne observée, ou soi-même.
/// C'est ce que les écrans doivent afficher comme « moi ».

@ProviderFor(viewerPerson)
final viewerPersonProvider = ViewerPersonProvider._();

/// La personne dont on regarde l'app : la personne observée, ou soi-même.
/// C'est ce que les écrans doivent afficher comme « moi ».

final class ViewerPersonProvider
    extends $FunctionalProvider<SelfPerson?, SelfPerson?, SelfPerson?>
    with $Provider<SelfPerson?> {
  /// La personne dont on regarde l'app : la personne observée, ou soi-même.
  /// C'est ce que les écrans doivent afficher comme « moi ».
  ViewerPersonProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'viewerPersonProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$viewerPersonHash();

  @$internal
  @override
  $ProviderElement<SelfPerson?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SelfPerson? create(Ref ref) {
    return viewerPerson(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SelfPerson? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SelfPerson?>(value),
    );
  }
}

String _$viewerPersonHash() => r'27bedb1d8b850f7efad5528ab6cd0b690038b746';

/// Une observation est-elle en cours ? (Raccourci de lecture pour l'UI.)

@ProviderFor(isImpersonating)
final isImpersonatingProvider = IsImpersonatingProvider._();

/// Une observation est-elle en cours ? (Raccourci de lecture pour l'UI.)

final class IsImpersonatingProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Une observation est-elle en cours ? (Raccourci de lecture pour l'UI.)
  IsImpersonatingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'isImpersonatingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$isImpersonatingHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return isImpersonating(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$isImpersonatingHash() => r'863f1c92b7daf0f9f8616d65fd2b2ec9fba48e8a';

@ProviderFor(dio)
final dioProvider = DioProvider._();

final class DioProvider extends $FunctionalProvider<Dio, Dio, Dio>
    with $Provider<Dio> {
  DioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dioProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dioHash();

  @$internal
  @override
  $ProviderElement<Dio> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Dio create(Ref ref) {
    return dio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Dio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Dio>(value),
    );
  }
}

String _$dioHash() => r'7d7de7686f596d60e5a467bf5a889fb640a82782';

@ProviderFor(sessionStore)
final sessionStoreProvider = SessionStoreProvider._();

final class SessionStoreProvider
    extends $FunctionalProvider<SessionStore, SessionStore, SessionStore>
    with $Provider<SessionStore> {
  SessionStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionStoreHash();

  @$internal
  @override
  $ProviderElement<SessionStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SessionStore create(Ref ref) {
    return sessionStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SessionStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SessionStore>(value),
    );
  }
}

String _$sessionStoreHash() => r'd090096e30bf2023a16f61f3115fc05f9f78fd42';

@ProviderFor(authRepository)
final authRepositoryProvider = AuthRepositoryProvider._();

final class AuthRepositoryProvider
    extends $FunctionalProvider<AuthRepository, AuthRepository, AuthRepository>
    with $Provider<AuthRepository> {
  AuthRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authRepositoryHash();

  @$internal
  @override
  $ProviderElement<AuthRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AuthRepository create(Ref ref) {
    return authRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AuthRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AuthRepository>(value),
    );
  }
}

String _$authRepositoryHash() => r'895af9a3c327d5db5b865ec77851b954a8e683e6';

@ProviderFor(authService)
final authServiceProvider = AuthServiceProvider._();

final class AuthServiceProvider
    extends $FunctionalProvider<AuthService, AuthService, AuthService>
    with $Provider<AuthService> {
  AuthServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authServiceHash();

  @$internal
  @override
  $ProviderElement<AuthService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AuthService create(Ref ref) {
    return authService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AuthService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AuthService>(value),
    );
  }
}

String _$authServiceHash() => r'c7917cfdc67b0da5648c3426c48971fbb05ca59e';

/// Pilote unique des transitions de session (ARCHITECTURE §8.2).

@ProviderFor(SessionController)
final sessionControllerProvider = SessionControllerProvider._();

/// Pilote unique des transitions de session (ARCHITECTURE §8.2).
final class SessionControllerProvider
    extends $NotifierProvider<SessionController, SessionState> {
  /// Pilote unique des transitions de session (ARCHITECTURE §8.2).
  SessionControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionControllerHash();

  @$internal
  @override
  SessionController create() => SessionController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SessionState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SessionState>(value),
    );
  }
}

String _$sessionControllerHash() => r'426b203c58d53579f3ace7b9e328be6a5229836b';

/// Pilote unique des transitions de session (ARCHITECTURE §8.2).

abstract class _$SessionController extends $Notifier<SessionState> {
  SessionState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<SessionState, SessionState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SessionState, SessionState>,
              SessionState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
