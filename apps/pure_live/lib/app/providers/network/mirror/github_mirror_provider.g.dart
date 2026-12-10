// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'github_mirror_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The acceleration setting, its remote list and the viewer's own entries.

@ProviderFor(GithubMirrorController)
final githubMirrorProvider = GithubMirrorControllerProvider._();

/// The acceleration setting, its remote list and the viewer's own entries.
final class GithubMirrorControllerProvider
    extends $NotifierProvider<GithubMirrorController, GithubMirrorState> {
  /// The acceleration setting, its remote list and the viewer's own entries.
  GithubMirrorControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'githubMirrorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$githubMirrorControllerHash();

  @$internal
  @override
  GithubMirrorController create() => GithubMirrorController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GithubMirrorState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GithubMirrorState>(value),
    );
  }
}

String _$githubMirrorControllerHash() =>
    r'39c008a212ba77aff24ab72c07ffbf540b598a78';

/// The acceleration setting, its remote list and the viewer's own entries.

abstract class _$GithubMirrorController extends $Notifier<GithubMirrorState> {
  GithubMirrorState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<GithubMirrorState, GithubMirrorState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<GithubMirrorState, GithubMirrorState>,
              GithubMirrorState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
