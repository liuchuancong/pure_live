// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vod_comment_replies.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The replies under one comment of [oid] — the 楼中楼 a floor expands —
/// paged by demand, twenty at a time (the station's own ceiling whatever is
/// asked for). The floor's own previews are what it shows folded; this is
/// the walk that follows. It lives as long as the expansion does.

@ProviderFor(VodCommentRepliesController)
final vodCommentRepliesProvider = VodCommentRepliesControllerFamily._();

/// The replies under one comment of [oid] — the 楼中楼 a floor expands —
/// paged by demand, twenty at a time (the station's own ceiling whatever is
/// asked for). The floor's own previews are what it shows folded; this is
/// the walk that follows. It lives as long as the expansion does.
final class VodCommentRepliesControllerProvider
    extends
        $NotifierProvider<VodCommentRepliesController, VodCommentRepliesState> {
  /// The replies under one comment of [oid] — the 楼中楼 a floor expands —
  /// paged by demand, twenty at a time (the station's own ceiling whatever is
  /// asked for). The floor's own previews are what it shows folded; this is
  /// the walk that follows. It lives as long as the expansion does.
  VodCommentRepliesControllerProvider._({
    required VodCommentRepliesControllerFamily super.from,
    required (int, int) super.argument,
  }) : super(
         retry: null,
         name: r'vodCommentRepliesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$vodCommentRepliesControllerHash();

  @override
  String toString() {
    return r'vodCommentRepliesProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  VodCommentRepliesController create() => VodCommentRepliesController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VodCommentRepliesState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VodCommentRepliesState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is VodCommentRepliesControllerProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vodCommentRepliesControllerHash() =>
    r'b82c3e33b336e46259db8662e793d4c9729f1960';

/// The replies under one comment of [oid] — the 楼中楼 a floor expands —
/// paged by demand, twenty at a time (the station's own ceiling whatever is
/// asked for). The floor's own previews are what it shows folded; this is
/// the walk that follows. It lives as long as the expansion does.

final class VodCommentRepliesControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          VodCommentRepliesController,
          VodCommentRepliesState,
          VodCommentRepliesState,
          VodCommentRepliesState,
          (int, int)
        > {
  VodCommentRepliesControllerFamily._()
    : super(
        retry: null,
        name: r'vodCommentRepliesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The replies under one comment of [oid] — the 楼中楼 a floor expands —
  /// paged by demand, twenty at a time (the station's own ceiling whatever is
  /// asked for). The floor's own previews are what it shows folded; this is
  /// the walk that follows. It lives as long as the expansion does.

  VodCommentRepliesControllerProvider call(int oid, int root) =>
      VodCommentRepliesControllerProvider._(argument: (oid, root), from: this);

  @override
  String toString() => r'vodCommentRepliesProvider';
}

/// The replies under one comment of [oid] — the 楼中楼 a floor expands —
/// paged by demand, twenty at a time (the station's own ceiling whatever is
/// asked for). The floor's own previews are what it shows folded; this is
/// the walk that follows. It lives as long as the expansion does.

abstract class _$VodCommentRepliesController
    extends $Notifier<VodCommentRepliesState> {
  late final _$args = ref.$arg as (int, int);
  int get oid => _$args.$1;
  int get root => _$args.$2;

  VodCommentRepliesState build(int oid, int root);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<VodCommentRepliesState, VodCommentRepliesState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VodCommentRepliesState, VodCommentRepliesState>,
              VodCommentRepliesState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args.$1, _$args.$2));
  }
}
