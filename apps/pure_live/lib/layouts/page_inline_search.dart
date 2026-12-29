import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart' show biliMusicSearchHandoffProvider;
import 'package:pure_live/modules/iptv/library/iptv_controller.dart';
import 'package:pure_live/modules/live/areas/areas.dart';
import 'package:pure_live/modules/live/favorites/favorites.dart';
import 'package:pure_live/modules/live/history/history.dart';
import 'package:pure_live/modules/live/multiview/multiview.dart' show multiviewSearchHandoffProvider;
import 'package:pure_live/modules/live/popular/popular.dart';
import 'package:pure_live/modules/live/recorder/recorder.dart';
import 'package:pure_live/modules/music/browse/search/music_search.dart';
import 'package:pure_live/shared/shared.dart';

/// The word a page's toolbar search takes: its hint and where the word goes.
///
/// The word lands in the page on screen — its own content in place, its
/// module's own search surface when the module has one — never a cold,
/// scopeless page elsewhere.
typedef PageInlineSearch = ({String hint, void Function(String word) take});

/// The current page's inline search, or null when the page has no list of its
/// own to search (the search pages with their own field, the toolbox, the
/// logs, the settings-like pages).
PageInlineSearch? pageInlineSearch(
  WidgetRef ref,
  Translations t,
  AppModule module,
  NavigationItem page, {
  required void Function(NavigationItem page) openPage,
  void Function(String word)? openOnlineSearch,
}) {
  switch (module) {
    case AppModule.live:
      // Each list page narrows its own content: the popular feed its rooms,
      // the areas page its catalogue, the follows, the records. The recorder
      // and the multiview act on a room instead: their word opens the room
      // search picker and the pick becomes a task or a cell.
      return switch (page) {
        NavigationItem.hot => (
          hint: t.common.searchHint,
          take: (word) => ref.read(popularInlineSearchProvider.notifier).search(word),
        ),
        NavigationItem.zones => (
          hint: t.areas.searchHint,
          take: (word) => ref.read(areasInlineSearchProvider.notifier).search(word),
        ),
        NavigationItem.favorites => (
          hint: t.common.searchHint,
          take: (word) => ref.read(favoritesInlineSearchProvider.notifier).search(word),
        ),
        NavigationItem.history => (
          hint: t.common.searchHint,
          take: (word) => ref.read(historySearchHandoffProvider.notifier).hand(word),
        ),
        NavigationItem.record => (
          hint: t.recorder.searchHint,
          take: (word) => ref.read(recorderSearchHandoffProvider.notifier).hand(word),
        ),
        NavigationItem.multiview => (
          hint: t.multiview.searchHint,
          take: (word) => ref.read(multiviewSearchHandoffProvider.notifier).hand(word),
        ),
        _ => null,
      };
    case AppModule.iptv:
      // The channel pages search their channels in place; the sources and the
      // rest have no list of channels to narrow.
      const searchable = {NavigationItem.channels};
      if (!searchable.contains(page)) return null;
      return (hint: t.iptv.searchChannels, take: (word) => ref.read(iptvSearchHandoffProvider.notifier).hand(word));
    case AppModule.vod:
      // Browsing pages send the shell search to the online VOD search route
      // (carrying ?q=); local management pages narrow their own loaded list
      // and say so in the hint rather than promising online search.
      const onlinePages = {NavigationItem.vod, NavigationItem.vodRegions, NavigationItem.vodRankings, NavigationItem.vodPgc};
      const localPages = {NavigationItem.vodPersonal, NavigationItem.vodDownloads};
      if (onlinePages.contains(page)) {
        final online = openOnlineSearch;
        if (online != null) return (hint: t.vod.searchHint, take: online);
        return (hint: t.vod.searchHint, take: (word) => ref.read(inlineFilterProvider(page).notifier).search(word));
      }
      if (!localPages.contains(page)) return null;
      return (hint: t.common.filterCurrentList, take: (word) => ref.read(inlineFilterProvider(page).notifier).search(word));
    case AppModule.huya:
      const onlineViews = {NavigationItem.huyaHome, NavigationItem.huyaChannels, NavigationItem.huyaRank};
      if (onlineViews.contains(page)) {
        final online = openOnlineSearch;
        if (online != null) return (hint: t.huya.searchHint, take: online);
        return (hint: t.huya.searchHint, take: (word) => ref.read(inlineFilterProvider(page).notifier).search(word));
      }
      if (page == NavigationItem.huyaDownloads) {
        return (hint: t.common.filterCurrentList, take: (word) => ref.read(inlineFilterProvider(page).notifier).search(word));
      }
      return null;
    case AppModule.music:
      // The search surface carries its own field — the discover page's
      // embedded bar, the library's field under its own — so the toolbar's
      // field there is the same box twice. The item is the surface's alone
      // (the page keeps the rail honest about the view it shows), so it
      // stands down; the other pages keep the handoff: their word walks
      // to the search view.
      if (page == NavigationItem.music) return null;
      return (
        hint: t.music.searchHint,
        take: (word) {
          ref.read(musicSearchHandoffProvider.notifier).hand(word);
          openPage(NavigationItem.music);
        },
      );
    case AppModule.biliMusic:
      // The same rule: the search view is the home item's own field, and
      // the page's tabs keep the rail honest about the view they show.
      if (page == NavigationItem.biliMusicHome) return null;
      return (
        hint: t.bilimusic.searchHint,
        take: (word) {
          ref.read(biliMusicSearchHandoffProvider.notifier).hand(word);
          openPage(NavigationItem.biliMusicHome);
        },
      );
    case AppModule.hongguo:
      // Browsing pages search online (the feed does not read inlineFilter, so
      // filtering locally there showed a box that did nothing); the owned
      // shelves narrow their own loaded series and label it as such.
      const onlinePages = {
        NavigationItem.hongguoHome,
        NavigationItem.hongguoFind,
        NavigationItem.hongguoLatest,
        NavigationItem.hongguoRank,
      };
      const shelfPages = {NavigationItem.hongguoFavorites, NavigationItem.hongguoHistory};
      if (onlinePages.contains(page)) {
        final online = openOnlineSearch;
        if (online != null) return (hint: t.hongguo.searchHint, take: online);
        return (hint: t.hongguo.searchHint, take: (word) => ref.read(inlineFilterProvider(page).notifier).search(word));
      }
      if (!shelfPages.contains(page)) return null;
      return (hint: t.common.filterCurrentList, take: (word) => ref.read(inlineFilterProvider(page).notifier).search(word));
  }
}

/// Asks for a word over the page in a panel: the title bar's field folded
/// into a sheet, for a window (or a module bar) too narrow to hold it. The
/// word goes where the page's own inline search would take it.
Future<void> showPageInlineSearch(BuildContext context, {required PageInlineSearch search}) => showAppPanel<void>(
  context: context,
  builder: (_) => _PageSearchPanel(search: search),
);

final class _PageSearchPanel extends StatefulWidget {
  const _PageSearchPanel({required this.search});

  final PageInlineSearch search;

  @override
  State<_PageSearchPanel> createState() => _PageSearchPanelState();
}

final class _PageSearchPanelState extends State<_PageSearchPanel> {
  late final TextEditingController _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _submit() {
    final word = _field.text.trim();
    if (word.isEmpty) return;
    widget.search.take(word);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AppPanel(
      title: Text(widget.search.hint),
      // One field is the whole content: the panel hugs it instead of keeping
      // the rows-floor, which would balloon a single line into a box.
      minChildHeight: 0,
      child: DsSearchField(
        controller: _field,
        autofocus: true,
        placeholder: widget.search.hint,
        semanticLabel: widget.search.hint,
        onSubmitted: (_) => _submit(),
      ),
    );
  }
}
