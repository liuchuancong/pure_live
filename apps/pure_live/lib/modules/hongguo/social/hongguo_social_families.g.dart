// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hongguo_social_families.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The pools, one per container: the keep-alive links outlive any one
/// family's page.

@ProviderFor(_socialLruPools)
final _socialLruPoolsProvider = _SocialLruPoolsProvider._();

/// The pools, one per container: the keep-alive links outlive any one
/// family's page.

final class _SocialLruPoolsProvider
    extends
        $FunctionalProvider<_SocialLruPools, _SocialLruPools, _SocialLruPools>
    with $Provider<_SocialLruPools> {
  /// The pools, one per container: the keep-alive links outlive any one
  /// family's page.
  _SocialLruPoolsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'_socialLruPoolsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$_socialLruPoolsHash();

  @$internal
  @override
  $ProviderElement<_SocialLruPools> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  _SocialLruPools create(Ref ref) {
    return _socialLruPools(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(_SocialLruPools value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<_SocialLruPools>(value),
    );
  }
}

String _$_socialLruPoolsHash() => r'99aaac95df151f9ec1974e6364208244da2c6efa';

/// One episode's comments and cursor pagination, cached by `(seriesId, episodeVid)`.

@ProviderFor(HongguoEpisodeCommentsFamily)
final hongguoEpisodeCommentsFamilyProvider =
    HongguoEpisodeCommentsFamilyFamily._();

/// One episode's comments and cursor pagination, cached by `(seriesId, episodeVid)`.
final class HongguoEpisodeCommentsFamilyProvider
    extends
        $NotifierProvider<HongguoEpisodeCommentsFamily, HongguoCommentsState> {
  /// One episode's comments and cursor pagination, cached by `(seriesId, episodeVid)`.
  HongguoEpisodeCommentsFamilyProvider._({
    required HongguoEpisodeCommentsFamilyFamily super.from,
    required HongguoCommentKey super.argument,
  }) : super(
         retry: null,
         name: r'hongguoEpisodeCommentsFamilyProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$hongguoEpisodeCommentsFamilyHash();

  @override
  String toString() {
    return r'hongguoEpisodeCommentsFamilyProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  HongguoEpisodeCommentsFamily create() => HongguoEpisodeCommentsFamily();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoCommentsState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoCommentsState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is HongguoEpisodeCommentsFamilyProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$hongguoEpisodeCommentsFamilyHash() =>
    r'44006f74a55fc71ca41c8a66d41d36a3d0101e3c';

/// One episode's comments and cursor pagination, cached by `(seriesId, episodeVid)`.

final class HongguoEpisodeCommentsFamilyFamily extends $Family
    with
        $ClassFamilyOverride<
          HongguoEpisodeCommentsFamily,
          HongguoCommentsState,
          HongguoCommentsState,
          HongguoCommentsState,
          HongguoCommentKey
        > {
  HongguoEpisodeCommentsFamilyFamily._()
    : super(
        retry: null,
        name: r'hongguoEpisodeCommentsFamilyProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One episode's comments and cursor pagination, cached by `(seriesId, episodeVid)`.

  HongguoEpisodeCommentsFamilyProvider call(HongguoCommentKey query) =>
      HongguoEpisodeCommentsFamilyProvider._(argument: query, from: this);

  @override
  String toString() => r'hongguoEpisodeCommentsFamilyProvider';
}

/// One episode's comments and cursor pagination, cached by `(seriesId, episodeVid)`.

abstract class _$HongguoEpisodeCommentsFamily
    extends $Notifier<HongguoCommentsState> {
  late final _$args = ref.$arg as HongguoCommentKey;
  HongguoCommentKey get query => _$args;

  HongguoCommentsState build(HongguoCommentKey query);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HongguoCommentsState, HongguoCommentsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HongguoCommentsState, HongguoCommentsState>,
              HongguoCommentsState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// A series' public reviews (整剧剧评), cached by `seriesId` alone.
///
/// Never blocked by an empty watch history: the pair read needs one real
/// episode vid for its player page URL, which is always the series' first
/// episode's vid from the detail listing (independent of where the viewer
/// stopped).

@ProviderFor(HongguoSeriesReviewsFamily)
final hongguoSeriesReviewsFamilyProvider = HongguoSeriesReviewsFamilyFamily._();

/// A series' public reviews (整剧剧评), cached by `seriesId` alone.
///
/// Never blocked by an empty watch history: the pair read needs one real
/// episode vid for its player page URL, which is always the series' first
/// episode's vid from the detail listing (independent of where the viewer
/// stopped).
final class HongguoSeriesReviewsFamilyProvider
    extends
        $NotifierProvider<
          HongguoSeriesReviewsFamily,
          HongguoPublicReviewsState
        > {
  /// A series' public reviews (整剧剧评), cached by `seriesId` alone.
  ///
  /// Never blocked by an empty watch history: the pair read needs one real
  /// episode vid for its player page URL, which is always the series' first
  /// episode's vid from the detail listing (independent of where the viewer
  /// stopped).
  HongguoSeriesReviewsFamilyProvider._({
    required HongguoSeriesReviewsFamilyFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'hongguoSeriesReviewsFamilyProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$hongguoSeriesReviewsFamilyHash();

  @override
  String toString() {
    return r'hongguoSeriesReviewsFamilyProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  HongguoSeriesReviewsFamily create() => HongguoSeriesReviewsFamily();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoPublicReviewsState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoPublicReviewsState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is HongguoSeriesReviewsFamilyProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$hongguoSeriesReviewsFamilyHash() =>
    r'57fa8a5c777252c53bc964c7178d29e3f6ab92a0';

/// A series' public reviews (整剧剧评), cached by `seriesId` alone.
///
/// Never blocked by an empty watch history: the pair read needs one real
/// episode vid for its player page URL, which is always the series' first
/// episode's vid from the detail listing (independent of where the viewer
/// stopped).

final class HongguoSeriesReviewsFamilyFamily extends $Family
    with
        $ClassFamilyOverride<
          HongguoSeriesReviewsFamily,
          HongguoPublicReviewsState,
          HongguoPublicReviewsState,
          HongguoPublicReviewsState,
          String
        > {
  HongguoSeriesReviewsFamilyFamily._()
    : super(
        retry: null,
        name: r'hongguoSeriesReviewsFamilyProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// A series' public reviews (整剧剧评), cached by `seriesId` alone.
  ///
  /// Never blocked by an empty watch history: the pair read needs one real
  /// episode vid for its player page URL, which is always the series' first
  /// episode's vid from the detail listing (independent of where the viewer
  /// stopped).

  HongguoSeriesReviewsFamilyProvider call(String seriesId) =>
      HongguoSeriesReviewsFamilyProvider._(argument: seriesId, from: this);

  @override
  String toString() => r'hongguoSeriesReviewsFamilyProvider';
}

/// A series' public reviews (整剧剧评), cached by `seriesId` alone.
///
/// Never blocked by an empty watch history: the pair read needs one real
/// episode vid for its player page URL, which is always the series' first
/// episode's vid from the detail listing (independent of where the viewer
/// stopped).

abstract class _$HongguoSeriesReviewsFamily
    extends $Notifier<HongguoPublicReviewsState> {
  late final _$args = ref.$arg as String;
  String get seriesId => _$args;

  HongguoPublicReviewsState build(String seriesId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<HongguoPublicReviewsState, HongguoPublicReviewsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HongguoPublicReviewsState, HongguoPublicReviewsState>,
              HongguoPublicReviewsState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// Related works of one series, cached by `seriesId`.

@ProviderFor(HongguoRelatedFamily)
final hongguoRelatedFamilyProvider = HongguoRelatedFamilyFamily._();

/// Related works of one series, cached by `seriesId`.
final class HongguoRelatedFamilyProvider
    extends $NotifierProvider<HongguoRelatedFamily, HongguoRelatedState> {
  /// Related works of one series, cached by `seriesId`.
  HongguoRelatedFamilyProvider._({
    required HongguoRelatedFamilyFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'hongguoRelatedFamilyProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$hongguoRelatedFamilyHash();

  @override
  String toString() {
    return r'hongguoRelatedFamilyProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  HongguoRelatedFamily create() => HongguoRelatedFamily();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoRelatedState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoRelatedState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is HongguoRelatedFamilyProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$hongguoRelatedFamilyHash() =>
    r'7ee01b0e39d2cb75c206cb21261e43c72dae4072';

/// Related works of one series, cached by `seriesId`.

final class HongguoRelatedFamilyFamily extends $Family
    with
        $ClassFamilyOverride<
          HongguoRelatedFamily,
          HongguoRelatedState,
          HongguoRelatedState,
          HongguoRelatedState,
          String
        > {
  HongguoRelatedFamilyFamily._()
    : super(
        retry: null,
        name: r'hongguoRelatedFamilyProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Related works of one series, cached by `seriesId`.

  HongguoRelatedFamilyProvider call(String seriesId) =>
      HongguoRelatedFamilyProvider._(argument: seriesId, from: this);

  @override
  String toString() => r'hongguoRelatedFamilyProvider';
}

/// Related works of one series, cached by `seriesId`.

abstract class _$HongguoRelatedFamily extends $Notifier<HongguoRelatedState> {
  late final _$args = ref.$arg as String;
  String get seriesId => _$args;

  HongguoRelatedState build(String seriesId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HongguoRelatedState, HongguoRelatedState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HongguoRelatedState, HongguoRelatedState>,
              HongguoRelatedState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
