// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cache.providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(appDatabase)
final appDatabaseProvider = AppDatabaseProvider._();

final class AppDatabaseProvider
    extends $FunctionalProvider<AppDatabase, AppDatabase, AppDatabase>
    with $Provider<AppDatabase> {
  AppDatabaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appDatabaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appDatabaseHash();

  @$internal
  @override
  $ProviderElement<AppDatabase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppDatabase create(Ref ref) {
    return appDatabase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppDatabase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppDatabase>(value),
    );
  }
}

String _$appDatabaseHash() => r'59cce38d45eeaba199eddd097d8e149d66f9f3e1';

@ProviderFor(personsCacheRepository)
final personsCacheRepositoryProvider = PersonsCacheRepositoryProvider._();

final class PersonsCacheRepositoryProvider
    extends
        $FunctionalProvider<
          PersonsCacheRepository,
          PersonsCacheRepository,
          PersonsCacheRepository
        >
    with $Provider<PersonsCacheRepository> {
  PersonsCacheRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'personsCacheRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$personsCacheRepositoryHash();

  @$internal
  @override
  $ProviderElement<PersonsCacheRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PersonsCacheRepository create(Ref ref) {
    return personsCacheRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PersonsCacheRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PersonsCacheRepository>(value),
    );
  }
}

String _$personsCacheRepositoryHash() =>
    r'00682778cf58660fb4e00fd101b38ba9c0253076';
