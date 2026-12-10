// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hongguo_social.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The comment client over the shared transport.

@ProviderFor(hongguoCommentClient)
final hongguoCommentClientProvider = HongguoCommentClientProvider._();

/// The comment client over the shared transport.

final class HongguoCommentClientProvider
    extends
        $FunctionalProvider<
          HongguoCommentClient,
          HongguoCommentClient,
          HongguoCommentClient
        >
    with $Provider<HongguoCommentClient> {
  /// The comment client over the shared transport.
  HongguoCommentClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoCommentClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoCommentClientHash();

  @$internal
  @override
  $ProviderElement<HongguoCommentClient> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  HongguoCommentClient create(Ref ref) {
    return hongguoCommentClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoCommentClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoCommentClient>(value),
    );
  }
}

String _$hongguoCommentClientHash() =>
    r'a3608f6db8af20e5d3d82eb91142b67eee8edbe1';

/// The public review reader over the shared transport.

@ProviderFor(hongguoPublicReviewsClient)
final hongguoPublicReviewsClientProvider =
    HongguoPublicReviewsClientProvider._();

/// The public review reader over the shared transport.

final class HongguoPublicReviewsClientProvider
    extends
        $FunctionalProvider<
          HongguoPublicReviewsClient,
          HongguoPublicReviewsClient,
          HongguoPublicReviewsClient
        >
    with $Provider<HongguoPublicReviewsClient> {
  /// The public review reader over the shared transport.
  HongguoPublicReviewsClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoPublicReviewsClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoPublicReviewsClientHash();

  @$internal
  @override
  $ProviderElement<HongguoPublicReviewsClient> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  HongguoPublicReviewsClient create(Ref ref) {
    return hongguoPublicReviewsClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoPublicReviewsClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoPublicReviewsClient>(value),
    );
  }
}

String _$hongguoPublicReviewsClientHash() =>
    r'cdbe2bfd2e1362196cef3ffc676d9d603ea269f7';

/// The related/reservation client over the shared transport.

@ProviderFor(hongguoRelatedClient)
final hongguoRelatedClientProvider = HongguoRelatedClientProvider._();

/// The related/reservation client over the shared transport.

final class HongguoRelatedClientProvider
    extends
        $FunctionalProvider<
          HongguoRelatedClient,
          HongguoRelatedClient,
          HongguoRelatedClient
        >
    with $Provider<HongguoRelatedClient> {
  /// The related/reservation client over the shared transport.
  HongguoRelatedClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoRelatedClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoRelatedClientHash();

  @$internal
  @override
  $ProviderElement<HongguoRelatedClient> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  HongguoRelatedClient create(Ref ref) {
    return hongguoRelatedClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoRelatedClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoRelatedClient>(value),
    );
  }
}

String _$hongguoRelatedClientHash() =>
    r'f906811761d9eca39f0ec67f470ccd212f535206';

/// Owns one episode's comment list; keyed swaps reset it.

@ProviderFor(HongguoCommentsController)
final hongguoCommentsProvider = HongguoCommentsControllerProvider._();

/// Owns one episode's comment list; keyed swaps reset it.
final class HongguoCommentsControllerProvider
    extends $NotifierProvider<HongguoCommentsController, HongguoCommentsState> {
  /// Owns one episode's comment list; keyed swaps reset it.
  HongguoCommentsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoCommentsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoCommentsControllerHash();

  @$internal
  @override
  HongguoCommentsController create() => HongguoCommentsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoCommentsState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoCommentsState>(value),
    );
  }
}

String _$hongguoCommentsControllerHash() =>
    r'b9372f63ef9c8b9710efa465e21842857fb40be7';

/// Owns one episode's comment list; keyed swaps reset it.

abstract class _$HongguoCommentsController
    extends $Notifier<HongguoCommentsState> {
  HongguoCommentsState build();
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
    return element.handleCreate(ref, build);
  }
}

/// Owns one episode's danmaku chain; a playback position poll feeds it.

@ProviderFor(HongguoDanmakuController)
final hongguoDanmakuProvider = HongguoDanmakuControllerProvider._();

/// Owns one episode's danmaku chain; a playback position poll feeds it.
final class HongguoDanmakuControllerProvider
    extends $NotifierProvider<HongguoDanmakuController, HongguoDanmakuState> {
  /// Owns one episode's danmaku chain; a playback position poll feeds it.
  HongguoDanmakuControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoDanmakuProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoDanmakuControllerHash();

  @$internal
  @override
  HongguoDanmakuController create() => HongguoDanmakuController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoDanmakuState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoDanmakuState>(value),
    );
  }
}

String _$hongguoDanmakuControllerHash() =>
    r'bba11dc84a4d744344f32bdc566e399047ed63de';

/// Owns one episode's danmaku chain; a playback position poll feeds it.

abstract class _$HongguoDanmakuController
    extends $Notifier<HongguoDanmakuState> {
  HongguoDanmakuState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HongguoDanmakuState, HongguoDanmakuState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HongguoDanmakuState, HongguoDanmakuState>,
              HongguoDanmakuState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Owns the public pages' reviews; a pair change resets it.

@ProviderFor(HongguoPublicReviewsController)
final hongguoPublicReviewsProvider = HongguoPublicReviewsControllerProvider._();

/// Owns the public pages' reviews; a pair change resets it.
final class HongguoPublicReviewsControllerProvider
    extends
        $NotifierProvider<
          HongguoPublicReviewsController,
          HongguoPublicReviewsState
        > {
  /// Owns the public pages' reviews; a pair change resets it.
  HongguoPublicReviewsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoPublicReviewsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoPublicReviewsControllerHash();

  @$internal
  @override
  HongguoPublicReviewsController create() => HongguoPublicReviewsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoPublicReviewsState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoPublicReviewsState>(value),
    );
  }
}

String _$hongguoPublicReviewsControllerHash() =>
    r'0cd50f8316a366e03b5b3cc619c471b088010e58';

/// Owns the public pages' reviews; a pair change resets it.

abstract class _$HongguoPublicReviewsController
    extends $Notifier<HongguoPublicReviewsState> {
  HongguoPublicReviewsState build();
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
    return element.handleCreate(ref, build);
  }
}

/// Owns one series' related list; keyed swaps reset it.

@ProviderFor(HongguoRelatedController)
final hongguoRelatedProvider = HongguoRelatedControllerProvider._();

/// Owns one series' related list; keyed swaps reset it.
final class HongguoRelatedControllerProvider
    extends $NotifierProvider<HongguoRelatedController, HongguoRelatedState> {
  /// Owns one series' related list; keyed swaps reset it.
  HongguoRelatedControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoRelatedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoRelatedControllerHash();

  @$internal
  @override
  HongguoRelatedController create() => HongguoRelatedController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoRelatedState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoRelatedState>(value),
    );
  }
}

String _$hongguoRelatedControllerHash() =>
    r'32223b3def003e8709cf6b104ac4b3da0b78b5e0';

/// Owns one series' related list; keyed swaps reset it.

abstract class _$HongguoRelatedController
    extends $Notifier<HongguoRelatedState> {
  HongguoRelatedState build();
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
    return element.handleCreate(ref, build);
  }
}
