part of 'player_surface.dart';

/// The room's own cover behind a picture that is not there.
///
/// It is the same image the feed and the follow list show, so a viewer who
/// opened this room recognises it; its extracted colour washes keep the
/// state's text legible without a second dark card on top of it.
final class _RoomCoverBackdrop extends StatelessWidget {
  const _RoomCoverBackdrop({required this.room});

  final LiveRoom room;

  @override
  Widget build(BuildContext context) {
    final cover = room.content.coverUrl.trim();
    if (cover.isEmpty) return const SizedBox.shrink();
    return PlayerAmbientBackdrop(art: cover);
  }
}

/// The art a portrait frame sits over: the room's cover, else the streamer's
/// avatar (the reference's chain after its one platform's blurred frame, which
/// no site here sends). Empty when the room has neither.
String _ambientArtOf(LiveRoom? room) {
  if (room == null) return '';
  final cover = room.content.coverUrl.trim();
  if (cover.isNotEmpty) return cover;
  return (room.anchor?.avatarUrl ?? '').trim();
}

/// What a vertical drag on the picture changes, decided where it began.
enum _PictureDrag {
  /// The volume, or on the left half the screen's brightness.
  adjust,

  /// The portrait full screen's middle third: the next or the previous room.
  switchRoom,

  /// The portrait full screen's lowest band: back to the page's own layout.
  restore,
}

extension _PlayerSurfaceStageParts on _PlayerSurfaceState {
  /// The TV room's key scope: the one stop that holds the keyboard when no
  /// control does, so the remote's Up and Down switch rooms instead of
  /// dying on the picture. The pointer builds pass through.
  Widget _tvScope(Widget child) {
    if (!widget.keepControls) return child;
    return Focus(focusNode: _scopeFocus, autofocus: true, onKeyEvent: _onScopeKey, child: child);
  }
}

/// The veil over a picture state's backdrop.
///
/// `cover` normally means "this state has the room's picture to show", so the
/// veil is lighter when the cover is actually drawn — otherwise the image would
/// be there only to be hidden. Every other level is the same dark the state has
/// always used.
Color _veilOf(RoomPictureDim dim, {required bool withCover}) => switch (dim) {
  RoomPictureDim.none => OnVideoColors.clear,
  RoomPictureDim.light => OnVideoColors.dimLight,
  RoomPictureDim.heavy => OnVideoColors.scrim,
  RoomPictureDim.cover => withCover ? OnVideoColors.paneGlass : OnVideoColors.coverDimHeavy,
};
