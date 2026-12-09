import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef IptvChannelSelection = ({String? channelId, bool play});

final class IptvChannelSelectionController extends Notifier<IptvChannelSelection> {
  @override
  IptvChannelSelection build() => (channelId: null, play: false);

  /// Whether the picked channel asked for playback to start.
  bool playRequested() => state.play;

  void select(String? channelId, {bool play = false}) {
    state = (channelId: channelId, play: play && channelId != null);
  }

  void clearPlayRequest() {
    if (!state.play) return;
    state = (channelId: state.channelId, play: false);
  }

  void clearIfMissing(bool Function(String channelId) exists) {
    final channelId = state.channelId;
    if (channelId == null || exists(channelId)) return;
    state = (channelId: null, play: false);
  }
}

final iptvChannelSelectionProvider = NotifierProvider<IptvChannelSelectionController, IptvChannelSelection>(
  IptvChannelSelectionController.new,
);
