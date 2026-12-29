// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_lyric_quick_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cached host support for desktop lyrics via the platform transport's
/// `isSupported()` — one query per session, never throws on missing plugin.

@ProviderFor(musicDesktopLyricSupported)
final musicDesktopLyricSupportedProvider =
    MusicDesktopLyricSupportedProvider._();

/// Cached host support for desktop lyrics via the platform transport's
/// `isSupported()` — one query per session, never throws on missing plugin.

final class MusicDesktopLyricSupportedProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  /// Cached host support for desktop lyrics via the platform transport's
  /// `isSupported()` — one query per session, never throws on missing plugin.
  MusicDesktopLyricSupportedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicDesktopLyricSupportedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicDesktopLyricSupportedHash();

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    return musicDesktopLyricSupported(ref);
  }
}

String _$musicDesktopLyricSupportedHash() =>
    r'bf0fceb20acafef7b68fa8c880aee6a51b5098c4';
