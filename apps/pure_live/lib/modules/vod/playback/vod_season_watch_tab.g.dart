// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vod_season_watch_tab.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The rail floor the viewer last stood on in one season, kept for the
/// session alone: the page rebuilds on every episode switch, and a rail that
/// was on the comments should not jump back to the episodes for it. Another
/// season starts over. Nothing here outlives the app — it is never written
/// to disk.

@ProviderFor(SeasonWatchTabMemory)
final seasonWatchTabMemoryProvider = SeasonWatchTabMemoryProvider._();

/// The rail floor the viewer last stood on in one season, kept for the
/// session alone: the page rebuilds on every episode switch, and a rail that
/// was on the comments should not jump back to the episodes for it. Another
/// season starts over. Nothing here outlives the app — it is never written
/// to disk.
final class SeasonWatchTabMemoryProvider
    extends
        $NotifierProvider<
          SeasonWatchTabMemory,
          ({int seasonId, SeasonWatchTab tab})?
        > {
  /// The rail floor the viewer last stood on in one season, kept for the
  /// session alone: the page rebuilds on every episode switch, and a rail that
  /// was on the comments should not jump back to the episodes for it. Another
  /// season starts over. Nothing here outlives the app — it is never written
  /// to disk.
  SeasonWatchTabMemoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'seasonWatchTabMemoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$seasonWatchTabMemoryHash();

  @$internal
  @override
  SeasonWatchTabMemory create() => SeasonWatchTabMemory();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(({int seasonId, SeasonWatchTab tab})? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<({int seasonId, SeasonWatchTab tab})?>(value),
    );
  }
}

String _$seasonWatchTabMemoryHash() =>
    r'a756e9c7394dd11f2dd2341a11814ad40323b3d1';

/// The rail floor the viewer last stood on in one season, kept for the
/// session alone: the page rebuilds on every episode switch, and a rail that
/// was on the comments should not jump back to the episodes for it. Another
/// season starts over. Nothing here outlives the app — it is never written
/// to disk.

abstract class _$SeasonWatchTabMemory
    extends $Notifier<({int seasonId, SeasonWatchTab tab})?> {
  ({int seasonId, SeasonWatchTab tab})? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              ({int seasonId, SeasonWatchTab tab})?,
              ({int seasonId, SeasonWatchTab tab})?
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                ({int seasonId, SeasonWatchTab tab})?,
                ({int seasonId, SeasonWatchTab tab})?
              >,
              ({int seasonId, SeasonWatchTab tab})?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
