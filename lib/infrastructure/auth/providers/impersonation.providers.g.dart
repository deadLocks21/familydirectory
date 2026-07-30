// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'impersonation.providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// L'observation en cours : la session **empruntée**, ou `null` (BRIEF §10.4).
///
/// Volontairement réduit à un porteur d'état, sans aucune dépendance sur un
/// service : c'est ce qui permet à `currentSession` de le consulter sans créer
/// de cycle avec la couche réseau. L'orchestration (appel API, invalidation des
/// caches) vit dans `ui/pages/admin/impersonation_actions.dart`.
///
/// **Jamais persisté.** Une observation qui survivrait au redémarrage de l'app
/// serait le piège classique : on rouvre Ma Tribu le lendemain en croyant être
/// soi-même. Elle meurt avec le processus, et de toute façon avec le jeton.

@ProviderFor(Impersonation)
final impersonationProvider = ImpersonationProvider._();

/// L'observation en cours : la session **empruntée**, ou `null` (BRIEF §10.4).
///
/// Volontairement réduit à un porteur d'état, sans aucune dépendance sur un
/// service : c'est ce qui permet à `currentSession` de le consulter sans créer
/// de cycle avec la couche réseau. L'orchestration (appel API, invalidation des
/// caches) vit dans `ui/pages/admin/impersonation_actions.dart`.
///
/// **Jamais persisté.** Une observation qui survivrait au redémarrage de l'app
/// serait le piège classique : on rouvre Ma Tribu le lendemain en croyant être
/// soi-même. Elle meurt avec le processus, et de toute façon avec le jeton.
final class ImpersonationProvider
    extends $NotifierProvider<Impersonation, Session?> {
  /// L'observation en cours : la session **empruntée**, ou `null` (BRIEF §10.4).
  ///
  /// Volontairement réduit à un porteur d'état, sans aucune dépendance sur un
  /// service : c'est ce qui permet à `currentSession` de le consulter sans créer
  /// de cycle avec la couche réseau. L'orchestration (appel API, invalidation des
  /// caches) vit dans `ui/pages/admin/impersonation_actions.dart`.
  ///
  /// **Jamais persisté.** Une observation qui survivrait au redémarrage de l'app
  /// serait le piège classique : on rouvre Ma Tribu le lendemain en croyant être
  /// soi-même. Elle meurt avec le processus, et de toute façon avec le jeton.
  ImpersonationProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'impersonationProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$impersonationHash();

  @$internal
  @override
  Impersonation create() => Impersonation();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Session? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Session?>(value),
    );
  }
}

String _$impersonationHash() => r'4ceb7eb15628fa0d8c9c88b6a8de10e36c62e283';

/// L'observation en cours : la session **empruntée**, ou `null` (BRIEF §10.4).
///
/// Volontairement réduit à un porteur d'état, sans aucune dépendance sur un
/// service : c'est ce qui permet à `currentSession` de le consulter sans créer
/// de cycle avec la couche réseau. L'orchestration (appel API, invalidation des
/// caches) vit dans `ui/pages/admin/impersonation_actions.dart`.
///
/// **Jamais persisté.** Une observation qui survivrait au redémarrage de l'app
/// serait le piège classique : on rouvre Ma Tribu le lendemain en croyant être
/// soi-même. Elle meurt avec le processus, et de toute façon avec le jeton.

abstract class _$Impersonation extends $Notifier<Session?> {
  Session? build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<Session?, Session?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Session?, Session?>,
              Session?,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
