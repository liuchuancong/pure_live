// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_source_prefs.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The source-management controller: turns the viewer's switches and drags
/// into persisted state.

@ProviderFor(MusicSourcePrefsController)
final musicSourcePrefsProvider = MusicSourcePrefsControllerProvider._();

/// The source-management controller: turns the viewer's switches and drags
/// into persisted state.
final class MusicSourcePrefsControllerProvider
    extends $NotifierProvider<MusicSourcePrefsController, MusicSourcePrefs> {
  /// The source-management controller: turns the viewer's switches and drags
  /// into persisted state.
  MusicSourcePrefsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSourcePrefsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSourcePrefsControllerHash();

  @$internal
  @override
  MusicSourcePrefsController create() => MusicSourcePrefsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicSourcePrefs value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicSourcePrefs>(value),
    );
  }
}

String _$musicSourcePrefsControllerHash() =>
    r'95f460cc89d72a71f3bae0b499c5dccaedb2f2cc';

/// The source-management controller: turns the viewer's switches and drags
/// into persisted state.

abstract class _$MusicSourcePrefsController
    extends $Notifier<MusicSourcePrefs> {
  MusicSourcePrefs build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MusicSourcePrefs, MusicSourcePrefs>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MusicSourcePrefs, MusicSourcePrefs>,
              MusicSourcePrefs,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
