// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_dislikes.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The reference's 不喜欢规则, reduced to what this module can honour: a song
/// that is disliked is skipped when the queue reaches it, every time, until
/// the rule is removed.

@ProviderFor(MusicDislikesController)
final musicDislikesProvider = MusicDislikesControllerProvider._();

/// The reference's 不喜欢规则, reduced to what this module can honour: a song
/// that is disliked is skipped when the queue reaches it, every time, until
/// the rule is removed.
final class MusicDislikesControllerProvider
    extends $NotifierProvider<MusicDislikesController, Set<String>> {
  /// The reference's 不喜欢规则, reduced to what this module can honour: a song
  /// that is disliked is skipped when the queue reaches it, every time, until
  /// the rule is removed.
  MusicDislikesControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicDislikesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicDislikesControllerHash();

  @$internal
  @override
  MusicDislikesController create() => MusicDislikesController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$musicDislikesControllerHash() =>
    r'd6d6be1894053092dbc6461c2a2bab6379796e7f';

/// The reference's 不喜欢规则, reduced to what this module can honour: a song
/// that is disliked is skipped when the queue reaches it, every time, until
/// the rule is removed.

abstract class _$MusicDislikesController extends $Notifier<Set<String>> {
  Set<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<String>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<String>, Set<String>>,
              Set<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
