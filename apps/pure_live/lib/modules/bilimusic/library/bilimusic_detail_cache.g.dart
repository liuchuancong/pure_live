// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bilimusic_detail_cache.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Session-cached detail provider for widget trees (aid, uploaderMid, parts,
/// tags and statistics).

@ProviderFor(biliMusicDetail)
final biliMusicDetailProvider = BiliMusicDetailFamily._();

/// Session-cached detail provider for widget trees (aid, uploaderMid, parts,
/// tags and statistics).

final class BiliMusicDetailProvider
    extends
        $FunctionalProvider<
          AsyncValue<VodDetail>,
          VodDetail,
          FutureOr<VodDetail>
        >
    with $FutureModifier<VodDetail>, $FutureProvider<VodDetail> {
  /// Session-cached detail provider for widget trees (aid, uploaderMid, parts,
  /// tags and statistics).
  BiliMusicDetailProvider._({
    required BiliMusicDetailFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'biliMusicDetailProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  static final $allTransitiveDependencies0 = vodClientProvider;

  @override
  String debugGetCreateSourceHash() => _$biliMusicDetailHash();

  @override
  String toString() {
    return r'biliMusicDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<VodDetail> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<VodDetail> create(Ref ref) {
    final argument = this.argument as String;
    return biliMusicDetail(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is BiliMusicDetailProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$biliMusicDetailHash() => r'd36733bf6ba11107138406e773a8b7e7951d655f';

/// Session-cached detail provider for widget trees (aid, uploaderMid, parts,
/// tags and statistics).

final class BiliMusicDetailFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<VodDetail>, String> {
  BiliMusicDetailFamily._()
    : super(
        retry: null,
        name: r'biliMusicDetailProvider',
        dependencies: <ProviderOrFamily>[vodClientProvider],
        $allTransitiveDependencies: <ProviderOrFamily>[
          BiliMusicDetailProvider.$allTransitiveDependencies0,
        ],
        isAutoDispose: false,
      );

  /// Session-cached detail provider for widget trees (aid, uploaderMid, parts,
  /// tags and statistics).

  BiliMusicDetailProvider call(String bvid) =>
      BiliMusicDetailProvider._(argument: bvid, from: this);

  @override
  String toString() => r'biliMusicDetailProvider';
}

/// Player extras (subtitle tracks, chapters, need-login-subtitle flag) for one
/// (bvid, cid) pair. Used by the work detail page's chapters and summary.

@ProviderFor(biliMusicPlayerExtra)
final biliMusicPlayerExtraProvider = BiliMusicPlayerExtraFamily._();

/// Player extras (subtitle tracks, chapters, need-login-subtitle flag) for one
/// (bvid, cid) pair. Used by the work detail page's chapters and summary.

final class BiliMusicPlayerExtraProvider
    extends
        $FunctionalProvider<
          AsyncValue<VodPlayerExtra>,
          VodPlayerExtra,
          FutureOr<VodPlayerExtra>
        >
    with $FutureModifier<VodPlayerExtra>, $FutureProvider<VodPlayerExtra> {
  /// Player extras (subtitle tracks, chapters, need-login-subtitle flag) for one
  /// (bvid, cid) pair. Used by the work detail page's chapters and summary.
  BiliMusicPlayerExtraProvider._({
    required BiliMusicPlayerExtraFamily super.from,
    required ({String bvid, int cid}) super.argument,
  }) : super(
         retry: null,
         name: r'biliMusicPlayerExtraProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  static final $allTransitiveDependencies0 = vodClientProvider;

  @override
  String debugGetCreateSourceHash() => _$biliMusicPlayerExtraHash();

  @override
  String toString() {
    return r'biliMusicPlayerExtraProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<VodPlayerExtra> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<VodPlayerExtra> create(Ref ref) {
    final argument = this.argument as ({String bvid, int cid});
    return biliMusicPlayerExtra(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is BiliMusicPlayerExtraProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$biliMusicPlayerExtraHash() =>
    r'991addc080173d76511e669d2e9a9ad4bf0dbad9';

/// Player extras (subtitle tracks, chapters, need-login-subtitle flag) for one
/// (bvid, cid) pair. Used by the work detail page's chapters and summary.

final class BiliMusicPlayerExtraFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<VodPlayerExtra>,
          ({String bvid, int cid})
        > {
  BiliMusicPlayerExtraFamily._()
    : super(
        retry: null,
        name: r'biliMusicPlayerExtraProvider',
        dependencies: <ProviderOrFamily>[vodClientProvider],
        $allTransitiveDependencies: <ProviderOrFamily>[
          BiliMusicPlayerExtraProvider.$allTransitiveDependencies0,
        ],
        isAutoDispose: true,
      );

  /// Player extras (subtitle tracks, chapters, need-login-subtitle flag) for one
  /// (bvid, cid) pair. Used by the work detail page's chapters and summary.

  BiliMusicPlayerExtraProvider call(({String bvid, int cid}) key) =>
      BiliMusicPlayerExtraProvider._(argument: key, from: this);

  @override
  String toString() => r'biliMusicPlayerExtraProvider';
}
