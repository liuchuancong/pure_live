// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_catalog.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The catalog shelves of [kind], rebuilt whenever the library or the
/// collection changes — the grouping is pure, so a shelf is its pool's answer.

@ProviderFor(musicCatalogGroups)
final musicCatalogGroupsProvider = MusicCatalogGroupsFamily._();

/// The catalog shelves of [kind], rebuilt whenever the library or the
/// collection changes — the grouping is pure, so a shelf is its pool's answer.

final class MusicCatalogGroupsProvider
    extends
        $FunctionalProvider<
          List<MusicCatalogGroup>,
          List<MusicCatalogGroup>,
          List<MusicCatalogGroup>
        >
    with $Provider<List<MusicCatalogGroup>> {
  /// The catalog shelves of [kind], rebuilt whenever the library or the
  /// collection changes — the grouping is pure, so a shelf is its pool's answer.
  MusicCatalogGroupsProvider._({
    required MusicCatalogGroupsFamily super.from,
    required MusicCatalogKind super.argument,
  }) : super(
         retry: null,
         name: r'musicCatalogGroupsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicCatalogGroupsHash();

  @override
  String toString() {
    return r'musicCatalogGroupsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<List<MusicCatalogGroup>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<MusicCatalogGroup> create(Ref ref) {
    final argument = this.argument as MusicCatalogKind;
    return musicCatalogGroups(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<MusicCatalogGroup> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<MusicCatalogGroup>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is MusicCatalogGroupsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicCatalogGroupsHash() =>
    r'1a6c14db5bc5b4ce8139bc07c0d86ab8aa7d676a';

/// The catalog shelves of [kind], rebuilt whenever the library or the
/// collection changes — the grouping is pure, so a shelf is its pool's answer.

final class MusicCatalogGroupsFamily extends $Family
    with $FunctionalFamilyOverride<List<MusicCatalogGroup>, MusicCatalogKind> {
  MusicCatalogGroupsFamily._()
    : super(
        retry: null,
        name: r'musicCatalogGroupsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The catalog shelves of [kind], rebuilt whenever the library or the
  /// collection changes — the grouping is pure, so a shelf is its pool's answer.

  MusicCatalogGroupsProvider call(MusicCatalogKind kind) =>
      MusicCatalogGroupsProvider._(argument: kind, from: this);

  @override
  String toString() => r'musicCatalogGroupsProvider';
}
