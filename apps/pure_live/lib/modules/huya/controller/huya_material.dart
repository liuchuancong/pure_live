import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_net/live_net.dart' show ClientProfile;
import 'package:live_vod/live_vod.dart' show HuyaMaterialApi, HuyaMaterialChannel, HuyaVideo;
// appLog rides the app barrel's own export; `networkFactoryProvider` below
// lives there too, so the import stays unscoped.
import 'package:pure_live/app/app.dart';

/// The material library's client over the shared transport.
///
/// The library's pages are server-rendered like the video site's, so they ask
/// as the same desktop browser over the same `api` profile, and the proxy
/// story stays the app shell's business. Nothing there asks for a login.
final huyaMaterialApiProvider = Provider<HuyaMaterialApi>((ref) {
  // The transport is the process's own: [DioFactory.create] hands the same
  // instance to every `api` caller, so closing it here would kill the next
  // request of the whole app.
  final http = ref.watch(networkFactoryProvider).create(profile: ClientProfile.api);
  return HuyaMaterialApi(http);
});

/// What the material page holds: the stands, the shelf on stage and its rows.
///
/// The library walks no pages and its pool is what its one page renders, so a
/// shelf's rows are the whole answer — the state carries no paging, only the
/// word a search is answering, because a search and a stand share the stage.
final class HuyaMaterialState {
  /// A material page.
  const new({
    this.channels = const <HuyaMaterialChannel>[],
    this.channelId = '',
    this.word = '',
    this.videos = const <HuyaVideo>[],
    this.loading = false,
    this.error,
  });

  /// The stands, in the library's own order; empty until first read.
  final List<HuyaMaterialChannel> channels;

  /// The stand on stage; `''` is the library's landing page, the week's picks.
  final String channelId;

  /// The word the rows answer; non-empty while a search holds the stage.
  final String word;

  /// The rows on stage, in the library's own order.
  final List<HuyaVideo> videos;

  /// Whether a shelf is in flight.
  final bool loading;

  /// The last failure.
  final Object? error;

  /// Copies with the fields a load replaces.
  HuyaMaterialState withShelf({required List<HuyaVideo> videos, required bool loading, Object? error}) =>
      HuyaMaterialState(
        channels: channels,
        channelId: channelId,
        word: word,
        videos: videos,
        loading: loading,
        error: error,
      );
}

/// The material library: its landing page, one stand at a time, and its own
/// search. Every shelf is one server-rendered page read whole.
final class HuyaMaterialController extends Notifier<HuyaMaterialState> {
  @override
  HuyaMaterialState build() => const HuyaMaterialState();

  /// Monotonic serial per shelf ask: re-asking the same word/stand while a
  /// read is still out leaves two flights matching the key-only guard, and
  /// the older one landing last must not erase the newer one's answer.
  int _shelfSerial = 0;

  /// Loads the stands and the landing page when the page arrives without
  /// them. A shelf the page already holds does not end the visit: a strip
  /// whose first read failed stays empty for the session otherwise, and no
  /// path on the page asks the stands again (the rank page's own rule — a
  /// failure is not a settled empty answer).
  Future<void> open() async {
    if (state.loading) return;
    if (state.videos.isEmpty) {
      await _stands();
      if (state.channelId.isEmpty && state.word.isEmpty) await _shelf();
      return;
    }
    if (state.channels.isEmpty) await _stands();
  }

  /// Reads the stands once; a failure there never takes the page down — the
  /// landing page and the search still answer. The write carries the shelf's
  /// own flags through: a search typed while the strip was still in flight
  /// has a load running, and a rebuild that drops its `loading` leaves the
  /// page reading settled while the answer is still out.
  Future<void> _stands() async {
    if (state.channels.isNotEmpty) return;
    try {
      final channels = await ref.read(huyaMaterialApiProvider).channels();
      if (!ref.mounted) return;
      state = HuyaMaterialState(
        channels: channels,
        channelId: state.channelId,
        word: state.word,
        videos: state.videos,
        loading: state.loading,
        error: state.error,
      );
    } on Object catch (failure) {
      // The strip simply stays empty; the page keeps its shelf and its
      // retry. The loss still speaks: a stands read that fails forever is
      // otherwise undiagnosable (the downloads persist keeps the same line).
      appLog.forCategory('huya.material').warning('the stands read failed', fields: {'error': '$failure'});
    }
  }

  /// Puts [channel] on stage, leaving any search behind.
  Future<void> select(HuyaMaterialChannel channel) async {
    state = HuyaMaterialState(channels: state.channels, channelId: channel.id);
    await _shelf();
  }

  /// Returns to the landing page.
  Future<void> backToHot() async {
    state = HuyaMaterialState(channels: state.channels);
    await _shelf();
  }

  /// Searches [word] over the library's own index; the stand stays chosen so
  /// leaving the answer returns where the search began.
  Future<void> search(String word) async {
    final trimmed = word.trim();
    if (trimmed.isEmpty) return;
    state = HuyaMaterialState(channels: state.channels, channelId: state.channelId, word: trimmed);
    await _shelf();
  }

  /// Reads the shelf on stage again.
  Future<void> retry() => _shelf();

  Future<void> _shelf() async {
    if (state.loading) return;
    final word = state.word;
    final channelId = state.channelId;
    final serial = ++_shelfSerial;
    state = state.withShelf(videos: const <HuyaVideo>[], loading: true);
    final api = ref.read(huyaMaterialApiProvider);
    try {
      final videos = switch ((word, channelId)) {
        ('', '') => await api.hot(),
        ('', final id) => await api.channel(id),
        (final w, _) => await api.search(w),
      };
      if (serial != _shelfSerial || !ref.mounted || state.word != word || state.channelId != channelId) return;
      state = state.withShelf(videos: videos, loading: false);
    } on Object catch (failure) {
      if (serial != _shelfSerial || !ref.mounted || state.word != word || state.channelId != channelId) return;
      // The failure keeps the type it was raised with (the browse walk's
      // rule — wrapping trades the transport's typed sentence for a string).
      state = state.withShelf(videos: const <HuyaVideo>[], loading: false, error: failure);
    }
  }
}

/// The material library's page.
final huyaMaterialProvider = NotifierProvider<HuyaMaterialController, HuyaMaterialState>(HuyaMaterialController.new);
