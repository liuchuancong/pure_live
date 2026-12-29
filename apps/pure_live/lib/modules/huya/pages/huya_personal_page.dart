import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_vod/live_vod.dart' show VodVideo;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_head_actions.dart' show PageHeadActionsScope;
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/huya/video/huya_video.dart';
import 'package:pure_live/modules/huya/widgets/huya_video_card.dart';
import 'package:pure_live/shared/shared.dart';

/// Which of the viewer's two shelves the page shows.
enum _HuyaPersonalTab { favourites, following }

/// The station's 个人 page — the B 站 page's own entry beside it: the videos
/// the viewer kept (the heart on a video page) and the uploaders they follow.
/// The station is a third party with no account to ask, so both shelves are
/// this device's and answer in the same frame: no sign-in, no first read to
/// wait for. The kept videos stand as the station's card wall, every tile's
/// corner ⋮ carrying the shelf's way out; the followed uploaders stand as
/// rows, each reading the station's card for its id.
final class HuyaPersonalPage extends ConsumerStatefulWidget {
  /// The station's personal page.
  const HuyaPersonalPage({super.key});

  @override
  ConsumerState<HuyaPersonalPage> createState() => _HuyaPersonalPageState();
}

final class _HuyaPersonalPageState extends ConsumerState<HuyaPersonalPage> {
  _HuyaPersonalTab _tab = _HuyaPersonalTab.favourites;

  final ScrollController _savedScroll = ScrollController();

  @override
  void dispose() {
    _savedScroll.dispose();
    super.dispose();
  }

  void _openVideo(String id) {
    if (id.isEmpty) return;
    unawaited(context.push('/huya/$id'));
  }

  /// Takes one row off the shelf; a shelf that refused the write says so —
  /// a tile still standing after its remove read as a dead button.
  Future<void> _remove(HuyaSavedVideo entry) async {
    final t = context.t;
    try {
      await ref.read(huyaFavouritesProvider.notifier).remove(entry.id);
    } on Object {
      if (!mounted) return;
      showDsToast(context: context, title: t.huya.savedRemoveFailed, status: DsStatus.danger);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    // The app's one page head — the title and the verbs at its end; a
    // narrow page hands the verbs to the shell's head under the entry that
    // opened it, the live module's rule (the station's own views' head).
    final head = PageLayoutScope.isNarrow(context)
        ? const PageHeadActionsScope(owner: NavigationItem.huyaPersonal, actions: [], child: SizedBox.shrink())
        : Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s4),
            child: ModulePageHead(title: t.huya.personal),
          );
    return PageSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          head,
          // The two shelves as the station's content tabs — the channel page's
          // 专区 bar's shape.
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, 0),
            child: DsTabs<_HuyaPersonalTab>(
              value: _tab,
              style: kModuleTabsStyle,
              semanticLabel: t.huya.personal,
              tabs: [
                DsTab(value: _HuyaPersonalTab.favourites, label: Text(t.huya.personalFavourites)),
                DsTab(value: _HuyaPersonalTab.following, label: Text(t.huya.personalFollowing)),
              ],
              onChanged: (tab) => setState(() => _tab = tab),
            ),
          ),
          Expanded(
            child: switch (_tab) {
              _HuyaPersonalTab.favourites => _favourites(ref.watch(huyaFavouritesProvider)),
              _HuyaPersonalTab.following => _following(inset, ref.watch(huyaFollowedUploadersProvider)),
            },
          ),
        ],
      ),
    );
  }

  /// The device shelf's wall: one video card per record the video page's
  /// heart wrote. The list is whole in hand (the store's own read), so the
  /// pager counts its local pages — the B 站 shelf's own shape.
  Widget _favourites(List<HuyaSavedVideo> saved) {
    final t = context.t;
    return AppFeedWall<VodVideo>(
      storageKey: 'huya-personal-saved',
      scrollController: _savedScroll,
      layout: CardLayout.grid,
      items: [for (final entry in saved) entry.video],
      isLoading: false,
      hasMore: false,
      onRetry: () {},
      emptyIcon: DsIcons.heart,
      emptyTitle: t.huya.favouritesEmptyTitle,
      emptyHint: t.huya.favouritesEmptyDescription,
      itemBuilder: (context, video) {
        final entry = saved.where((entry) => entry.id == video.id).first;
        return HuyaVideoCard(
          video: video,
          onOpen: () => _openVideo(entry.id),
          menuBuilder: (menuContext) => MusicCoverCardMenu(
            semanticLabel: menuContext.t.huya.favouritesRemove,
            items: [
              DsMenuItem(
                leading: const DsIcon(DsIcons.x),
                label: Text(menuContext.t.huya.favouritesRemove),
                onPressed: () => unawaited(_remove(entry)),
              ),
            ],
          ),
        );
      },
    );
  }

  /// The followed uploaders, one row each under the list's own card: the
  /// row opens the uploader's page, the follow's way out rides its end.
  Widget _following(double inset, Set<String> followed) {
    final t = context.t;
    if (followed.isEmpty) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.heartPlus),
          title: Text(t.huya.followingEmptyTitle),
          description: Text(t.huya.followingEmptyDescription),
        ),
      );
    }
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s24),
      child: DsListSection(children: [for (final uid in followed) _HuyaUploaderRow(uid: uid)]),
    );
  }
}

/// One followed uploader's row: the station's card for the id — the face,
/// the name, the figures — and the follow at its end. A card still on its
/// way, or one the station never answers, still names the id: the shelf
/// never shows a blank line.
final class _HuyaUploaderRow extends ConsumerWidget {
  const _HuyaUploaderRow({required this.uid});

  /// The uploader's station id — the follow list's own entry.
  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final uploader = ref.watch(huyaUploaderCardProvider(uid)).value;
    final name = uploader == null || uploader.name.trim().isEmpty ? uid : uploader.name;
    final figures = [
      if (uploader?.videoCount case final count? when count > 0) '${AudienceFormat.format(count)} ${t.huya.videoCount}',
      if (uploader?.subscriberCount case final count? when count > 0) '${AudienceFormat.format(count)} ${t.huya.fans}',
    ].join(' · ');
    return DsListRow(
      leading: DsAvatar(
        initials: avatarInitials(name),
        image: uploader == null || uploader.avatar.isEmpty
            ? null
            : cachedImage(uploader.avatar, policy: ImageCachePolicies.avatar),
        size: DsSize.md,
        semanticLabel: name,
      ),
      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      description: figures.isEmpty ? null : Text(figures, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: DsButton(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        leading: DsIcon(DsIcons.heart, size: theme.sizes.iconSm),
        onPressed: () => unawaited(_unfollow(context, ref, uid)),
        child: Text(t.room.unfollow),
      ),
      onPressed: () => unawaited(context.push('/huya/u/$uid')),
      semanticLabel: name,
    );
  }

  /// Drops the follow; a list that refused the write says so.
  Future<void> _unfollow(BuildContext context, WidgetRef ref, String uid) async {
    final t = context.t;
    try {
      await ref.read(huyaFollowedUploadersProvider.notifier).toggle(uid);
    } on Object {
      if (!context.mounted) return;
      showDsToast(context: context, title: t.favorites.followFailed, status: DsStatus.danger);
    }
  }
}
