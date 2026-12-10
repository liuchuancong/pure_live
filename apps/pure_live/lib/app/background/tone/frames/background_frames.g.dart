// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'background_frames.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The last frame the wallpaper video decoded, so the tone can be read off
/// it. Keyed by uri: a frame of the previous clip says nothing about the one
/// playing now.

@ProviderFor(BackgroundVideoFrame)
final backgroundVideoFrameProvider = BackgroundVideoFrameProvider._();

/// The last frame the wallpaper video decoded, so the tone can be read off
/// it. Keyed by uri: a frame of the previous clip says nothing about the one
/// playing now.
final class BackgroundVideoFrameProvider
    extends
        $NotifierProvider<
          BackgroundVideoFrame,
          ({Uint8List bytes, String uri})?
        > {
  /// The last frame the wallpaper video decoded, so the tone can be read off
  /// it. Keyed by uri: a frame of the previous clip says nothing about the one
  /// playing now.
  BackgroundVideoFrameProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backgroundVideoFrameProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backgroundVideoFrameHash();

  @$internal
  @override
  BackgroundVideoFrame create() => BackgroundVideoFrame();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(({Uint8List bytes, String uri})? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<({Uint8List bytes, String uri})?>(
        value,
      ),
    );
  }
}

String _$backgroundVideoFrameHash() =>
    r'213ed5d6cf6b78fec6866bd2a3192604225895ca';

/// The last frame the wallpaper video decoded, so the tone can be read off
/// it. Keyed by uri: a frame of the previous clip says nothing about the one
/// playing now.

abstract class _$BackgroundVideoFrame
    extends $Notifier<({Uint8List bytes, String uri})?> {
  ({Uint8List bytes, String uri})? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              ({Uint8List bytes, String uri})?,
              ({Uint8List bytes, String uri})?
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                ({Uint8List bytes, String uri})?,
                ({Uint8List bytes, String uri})?
              >,
              ({Uint8List bytes, String uri})?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
