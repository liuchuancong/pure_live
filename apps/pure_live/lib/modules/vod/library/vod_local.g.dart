// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vod_local.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The device's own videos: the folder the app downloads into, the folders
/// the viewer added, and the files they hold.
///
/// The scan reads the file tree directly — a bare directory walk, no engine
/// probe — because a file's facts (name, container, size, modified) are what
/// a library row can show without opening it, and playback hands the path to
/// the media preview page whole. The download folder is a root whether or not
/// anyone added it: a video the viewer downloaded is a file on their device,
/// and until now it sat outside the library until they pointed at the same
/// folder by hand. It is not a choice, so it is not stored in
/// [kVodLocalRootsKey] and offers no way to be dropped — and moving the
/// download folder in settings moves the root with it, because this reads it
/// from the storage layout rather than remembering a path.
///
/// The download queue is watched the music library's way: the settled set of
/// finished downloads decides whether a rescan has anything new to read, so
/// progress ticks never rescan a dozen times a minute.

@ProviderFor(VodLocalController)
final vodLocalProvider = VodLocalControllerProvider._();

/// The device's own videos: the folder the app downloads into, the folders
/// the viewer added, and the files they hold.
///
/// The scan reads the file tree directly — a bare directory walk, no engine
/// probe — because a file's facts (name, container, size, modified) are what
/// a library row can show without opening it, and playback hands the path to
/// the media preview page whole. The download folder is a root whether or not
/// anyone added it: a video the viewer downloaded is a file on their device,
/// and until now it sat outside the library until they pointed at the same
/// folder by hand. It is not a choice, so it is not stored in
/// [kVodLocalRootsKey] and offers no way to be dropped — and moving the
/// download folder in settings moves the root with it, because this reads it
/// from the storage layout rather than remembering a path.
///
/// The download queue is watched the music library's way: the settled set of
/// finished downloads decides whether a rescan has anything new to read, so
/// progress ticks never rescan a dozen times a minute.
final class VodLocalControllerProvider
    extends $NotifierProvider<VodLocalController, VodLocalState> {
  /// The device's own videos: the folder the app downloads into, the folders
  /// the viewer added, and the files they hold.
  ///
  /// The scan reads the file tree directly — a bare directory walk, no engine
  /// probe — because a file's facts (name, container, size, modified) are what
  /// a library row can show without opening it, and playback hands the path to
  /// the media preview page whole. The download folder is a root whether or not
  /// anyone added it: a video the viewer downloaded is a file on their device,
  /// and until now it sat outside the library until they pointed at the same
  /// folder by hand. It is not a choice, so it is not stored in
  /// [kVodLocalRootsKey] and offers no way to be dropped — and moving the
  /// download folder in settings moves the root with it, because this reads it
  /// from the storage layout rather than remembering a path.
  ///
  /// The download queue is watched the music library's way: the settled set of
  /// finished downloads decides whether a rescan has anything new to read, so
  /// progress ticks never rescan a dozen times a minute.
  VodLocalControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodLocalProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodLocalControllerHash();

  @$internal
  @override
  VodLocalController create() => VodLocalController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VodLocalState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VodLocalState>(value),
    );
  }
}

String _$vodLocalControllerHash() =>
    r'bc69072c76a482c3ddd26f1f1ae207679b19efcd';

/// The device's own videos: the folder the app downloads into, the folders
/// the viewer added, and the files they hold.
///
/// The scan reads the file tree directly — a bare directory walk, no engine
/// probe — because a file's facts (name, container, size, modified) are what
/// a library row can show without opening it, and playback hands the path to
/// the media preview page whole. The download folder is a root whether or not
/// anyone added it: a video the viewer downloaded is a file on their device,
/// and until now it sat outside the library until they pointed at the same
/// folder by hand. It is not a choice, so it is not stored in
/// [kVodLocalRootsKey] and offers no way to be dropped — and moving the
/// download folder in settings moves the root with it, because this reads it
/// from the storage layout rather than remembering a path.
///
/// The download queue is watched the music library's way: the settled set of
/// finished downloads decides whether a rescan has anything new to read, so
/// progress ticks never rescan a dozen times a minute.

abstract class _$VodLocalController extends $Notifier<VodLocalState> {
  VodLocalState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VodLocalState, VodLocalState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VodLocalState, VodLocalState>,
              VodLocalState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
