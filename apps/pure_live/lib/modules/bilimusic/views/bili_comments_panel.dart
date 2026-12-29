import 'dart:async' show Future, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart' show SiteIds;
import 'package:live_vod/live_vod.dart' show VodComment;
import 'package:pure_live/features/account/account.dart' show accountsProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_detail_cache.dart';
import 'package:pure_live/modules/bilimusic/views/bili_login_prompt.dart';
import 'package:pure_live/modules/bilimusic/views/bili_summary_card.dart';
import 'package:pure_live/modules/vod/social/vod_comment_replies.dart' show vodCommentRepliesProvider;
import 'package:pure_live/modules/vod/social/vod_social.dart'
    show VodCommentsController, VodCommentsState, vodCommentsProvider, vodWriteReadyProvider;
import 'package:pure_live/modules/vod/widgets/vod_comment_widgets.dart'
    show VodCommentRow, VodCommentsSortRow, kVodCommentMaxLength;
import 'package:pure_live/shared/network/failure_text.dart' show vodActionFailureText, vodFailureText;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;

/// Draft state of a comment composer, owned by the hosting page's State so
/// a narrow document flow can put the list in slivers and the input bar at
/// the page's bottom while they still share one draft.
final class BiliCommentDraft {
  final TextEditingController text = TextEditingController();
  final FocusNode focus = FocusNode();
  VodComment? replyComment;
  int replyRoot = 0;
  bool sending = false;
  String? error;

  void clearReply() {
    replyComment = null;
    replyRoot = 0;
    error = null;
  }

  void dispose() {
    text.dispose();
    focus.dispose();
  }
}

/// The B站 comment floor for an archive `aid` — backed by `vodCommentsProvider`
/// (real `comments` pagination, hot/new sort, like, post, delete) and
/// `VodCommentRow`'s real `commentReplies` 20-per-page reply threads.
///
/// [sliver] false returns a bounded box (`ListView.builder` + optional fixed
/// composer when hosted in a panel caller wraps with its own composer);
/// [sliver] true returns one lazy `Sliver` for the page's single outer
/// `CustomScrollView` — never a fixed-height inner scroll box.
final class BiliCommentsList extends ConsumerStatefulWidget {
  const BiliCommentsList({
    required this.aid,
    required this.draft,
    required this.onReply,
    this.sliver = false,
    this.showSummary = false,
    this.cid = 0,
    this.upMid = 0,
    this.onSeek,
    super.key,
  });

  final int aid;
  final BiliCommentDraft draft;
  final void Function(VodComment comment, int root) onReply;
  final bool sliver;
  final bool showSummary;
  final int cid;
  final int upMid;
  final ValueChanged<Duration>? onSeek;

  @override
  ConsumerState<BiliCommentsList> createState() => _BiliCommentsListState();
}

final class _BiliCommentsListState extends ConsumerState<BiliCommentsList> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _open();
    });
  }

  @override
  void didUpdateWidget(covariant BiliCommentsList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.aid != widget.aid && widget.aid > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _open();
      });
    }
  }

  void _open() {
    if (widget.aid > 0) {
      unawaited(ref.read(vodCommentsProvider.notifier).open(widget.aid));
    }
  }

  Future<void> _like(int id) async {
    try {
      await ref.read(vodCommentsProvider.notifier).toggleLike(widget.aid, id);
    } on Object catch (error) {
      if (!mounted) return;
      showDsToast(context: context, title: vodActionFailureText(error), status: DsStatus.danger);
    }
  }

  Future<void> _delete(VodComment comment, {required int root}) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.vod.commentDeleteConfirmTitle,
      description: t.vod.commentDeleteConfirmDesc,
      confirmLabel: t.vod.commentDelete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(vodCommentsProvider.notifier).delete(widget.aid, comment.id, root: root);
      if (!mounted) return;
      showDsToast(context: context, title: t.vod.commentDeleted, status: DsStatus.success);
    } on Object catch (error) {
      if (!mounted) return;
      showDsToast(context: context, title: vodActionFailureText(error), status: DsStatus.danger);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Refresh comment liked flags and permissions when B站 sign-in changes.
    ref.listen<bool>(vodWriteReadyProvider, (previous, next) {
      if (previous != next) unawaited(ref.read(vodCommentsProvider.notifier).refresh(widget.aid));
    });
    ref.listen(accountsProvider.select((a) => a.credentials[SiteIds.bilibili]?.userId), (_, _) {
      unawaited(ref.read(vodCommentsProvider.notifier).refresh(widget.aid));
    });

    final state = ref.watch(vodCommentsProvider.select((m) => m[widget.aid]));
    final comments = state?.comments ?? const <VodComment>[];
    final loading = state?.loading ?? true;
    final controller = ref.read(vodCommentsProvider.notifier);

    Widget itemAt(BuildContext context, int index) {
      if (index == 0) {
        return _FloorHeader(
          aid: widget.aid,
          state: state,
          loading: loading,
          showSummary: widget.showSummary,
          cid: widget.cid,
          upMid: widget.upMid,
          onSeek: widget.onSeek,
          onSort: (sort) => unawaited(controller.setSort(widget.aid, sort)),
          onRetry: () => unawaited(controller.retry(widget.aid)),
        );
      }
      final commentIndex = index - 1;
      if (commentIndex >= 0 && commentIndex < comments.length) {
        return Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (commentIndex > 0) const DsDivider(),
              VodCommentRow(
                aid: widget.aid,
                comment: comments[commentIndex],
                uploaderMid: widget.upMid > 0 ? widget.upMid : state?.uploaderMid,
                onReply: widget.onReply,
                onLike: (id) => unawaited(_like(id)),
                onDelete: (c, root) => unawaited(_delete(c, root: root)),
              ),
            ],
          ),
        );
      }
      // Footer (load more / append failure / end spacing).
      final failure = state?.error;
      final hasMore = state?.hasMore ?? false;
      return Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: DsSpace.s16, horizontal: DsSpace.s4),
        child: Center(
          child: failure != null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: DsSpace.s8,
                  children: [
                    Text(
                      vodFailureText(failure),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: DsTheme.of(context).typography.caption
                          .copyWith(color: DsTheme.colorsOf(context).danger.text),
                    ),
                    DsButton(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      onPressed: () => unawaited(controller.retry(widget.aid)),
                      child: Text(context.t.common.retry),
                    ),
                  ],
                )
              : hasMore
              ? (loading
                    ? const DsSpinner()
                    : DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: () => unawaited(controller.loadMore(widget.aid)),
                        child: Text(context.t.vod.loadMore),
                      ))
              : const SizedBox(height: DsSpace.s8),
        ),
      );
    }

    final itemCount = 1 + comments.length + 1;
    if (widget.sliver) {
      return SliverPadding(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s8),
        sliver: SliverList(delegate: SliverChildBuilderDelegate(itemAt, childCount: itemCount)),
      );
    }
    return ListView.builder(
      key: PageStorageKey('bili-comments-${widget.aid}'),
      padding: const EdgeInsetsDirectional.only(bottom: DsSpace.s16),
      itemCount: itemCount,
      itemBuilder: itemAt,
    );
  }
}

final class _FloorHeader extends StatelessWidget {
  const _FloorHeader({
    required this.aid,
    required this.state,
    required this.loading,
    required this.showSummary,
    required this.cid,
    required this.upMid,
    required this.onSeek,
    required this.onSort,
    required this.onRetry,
  });

  final int aid;
  final VodCommentsState? state;
  final bool loading;
  final bool showSummary;
  final int cid;
  final int upMid;
  final ValueChanged<Duration>? onSeek;
  final ValueChanged<int> onSort;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final comments = state?.comments ?? const <VodComment>[];
    final firstFailure = state?.error != null && comments.isEmpty;
    final empty = state != null && state!.error == null && comments.isEmpty && !state!.hasMore && !loading;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s8,
        children: [
          VodCommentsSortRow(
            sort: state?.sort ?? VodCommentsController.sortHot,
            total: state?.total ?? 0,
            enabled: !loading,
            onPick: onSort,
          ),
          if (showSummary && cid > 0 && onSeek != null)
            BiliSummaryCard(aid: aid, cid: cid, upMid: upMid > 0 ? upMid : (state?.uploaderMid ?? 0), onSeek: onSeek!),
          if (firstFailure)
            _CommentErrorBox(error: state!.error, onRetry: onRetry)
          else if (loading && comments.isEmpty)
            const Padding(
              padding: EdgeInsetsDirectional.symmetric(vertical: DsSpace.s24),
              child: Center(child: DsSpinner()),
            )
          else if (empty)
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(vertical: DsSpace.s20),
              child: Text(t.vod.commentsEmpty, style: theme.typography.body.copyWith(color: colors.textMuted)),
            ),
        ],
      ),
    );
  }
}

final class _CommentErrorBox extends StatelessWidget {
  const _CommentErrorBox({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: DsSpace.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: DsSpace.s8,
        children: [
          Text(
            vodFailureText(error),
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: DsTheme.of(context).typography.body.copyWith(color: DsTheme.colorsOf(context).danger.text),
          ),
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            onPressed: onRetry,
            child: Text(t.common.retry),
          ),
        ],
      ),
    );
  }
}

/// The fixed composer bar for B站 comments:
/// - guest: 「登录后参与讨论」+ 扫码/网页登录按钮 — NO fake input box;
/// - signed in & floor open: `Expanded(DsTextField)` + natural-width `发送`
///   button (never squeezed), reply-target banner, char counter and real
///   server error line. Only a successful `post` clears and toasts.
final class BiliCommentComposerBar extends ConsumerStatefulWidget {
  const BiliCommentComposerBar({
    required this.aid,
    required this.bvid,
    required this.draft,
    this.bottomClearance = 0,
    super.key,
  });

  final int aid;
  final String bvid;
  final BiliCommentDraft draft;
  final double bottomClearance;

  @override
  ConsumerState<BiliCommentComposerBar> createState() => _BiliCommentComposerBarState();
}

final class _BiliCommentComposerBarState extends ConsumerState<BiliCommentComposerBar> {
  @override
  void initState() {
    super.initState();
    widget.draft.text.addListener(_onDraftText);
  }

  @override
  void didUpdateWidget(covariant BiliCommentComposerBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.draft, widget.draft)) {
      oldWidget.draft.text.removeListener(_onDraftText);
      widget.draft.text.addListener(_onDraftText);
    }
  }

  @override
  void dispose() {
    widget.draft.text.removeListener(_onDraftText);
    super.dispose();
  }

  void _onDraftText() {
    if (mounted) setState(() {});
  }

  Future<void> _send() async {
    final draft = widget.draft;
    final message = draft.text.text.trim();
    final t = context.t;
    if (message.isEmpty || draft.sending || widget.aid <= 0) return;
    if (message.runes.length > kVodCommentMaxLength) {
      setState(() => draft.error = t.vod.commentTooLong);
      return;
    }
    final reply = draft.replyComment;
    setState(() {
      draft
        ..sending = true
        ..error = null;
    });
    try {
      await ref
          .read(vodCommentsProvider.notifier)
          .post(
            widget.aid,
            message,
            root: draft.replyRoot,
            parent: reply?.id ?? 0,
            bvid: widget.bvid,
            replyTo: reply?.author,
          );
      if (!mounted) return;
      final root = draft.replyRoot;
      draft.text.clear();
      setState(() {
        draft
          ..sending = false
          ..clearReply();
      });
      draft.focus.unfocus();
      if (root > 0) {
        // Reload the expanded reply thread so the new reply joins it too.
        ref.invalidate(vodCommentRepliesProvider(widget.aid, root));
      }
      showDsToast(context: context, title: t.vod.commentPosted, status: DsStatus.success);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        draft
          ..sending = false
          ..error = vodActionFailureText(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final writable = ref.watch(vodWriteReadyProvider);
    final state = ref.watch(vodCommentsProvider.select((m) => m[widget.aid]));
    final stationHint = state?.inputHint?.trim() ?? '';
    final closed = writable && state?.inputDisabled == true;
    final draft = widget.draft;

    Widget body;
    if (!writable) {
      body = Container(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
        decoration: DsBoxDecoration(
          color: colors.control,
          borderRadius: BorderRadius.circular(theme.radii.control(12)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                t.bilimusic.loginToComment,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.body.copyWith(color: colors.text),
              ),
            ),
            const SizedBox(width: DsSpace.s8),
            DsButton(
              variant: DsButtonVariant.primary,
              size: DsSize.sm,
              onPressed: () => unawaited(showBiliMusicLoginPrompt(context, reason: t.bilimusic.loginToComment)),
              child: Text(t.vod.signIn),
            ),
          ],
        ),
      );
    } else if (closed) {
      body = Text(
        stationHint.isNotEmpty ? stationHint : t.vod.commentClosed,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.typography.caption.copyWith(color: colors.textMuted),
      );
    } else {
      final count = draft.text.text.runes.length;
      final canSend = count > 0 && count <= kVodCommentMaxLength && !draft.sending;
      final placeholder = stationHint.isNotEmpty ? stationHint : t.vod.commentInputHint;
      body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s4,
        children: [
          if (draft.replyComment != null)
            Row(
              children: [
                DsIcon(DsIcons.cornerDownRight, size: 14, color: colors.accentText),
                const SizedBox(width: DsSpace.s4),
                Expanded(
                  child: Text(
                    t.vod.commentReplyTo(name: draft.replyComment!.author),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: colors.accentText),
                  ),
                ),
                DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.xs,
                  semanticLabel: t.common.close,
                  icon: const DsIcon(DsIcons.x, size: 14),
                  onPressed: draft.sending ? null : () => setState(draft.clearReply),
                ),
              ],
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: DsTextField(
                  controller: draft.text,
                  focusNode: draft.focus,
                  placeholder: placeholder,
                  semanticLabel: t.vod.commentInputHint,
                  enabled: !draft.sending,
                  onSubmitted: (_) {
                    if (canSend) unawaited(_send());
                  },
                ),
              ),
              const SizedBox(width: DsSpace.s8),
              DsButton(
                variant: DsButtonVariant.primary,
                size: DsSize.md,
                loading: draft.sending,
                semanticLabel: t.vod.commentSend,
                onPressed: canSend ? () => unawaited(_send()) : null,
                child: Text(t.vod.commentSend),
              ),
            ],
          ),
          if (count > 800 || draft.error != null)
            Row(
              children: [
                Expanded(
                  child: Text(
                    draft.error ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: colors.danger.text),
                  ),
                ),
                if (count > 800)
                  Text(
                    t.vod.commentCountLeft(count: count),
                    style: theme.typography.numeric(
                      theme.typography.caption.copyWith(
                        color: count > kVodCommentMaxLength ? colors.danger.text : colors.textSubtle,
                      ),
                    ),
                  ),
              ],
            ),
        ],
      );
    }

    return Container(
      padding: EdgeInsetsDirectional.fromSTEB(
        DsSpace.s12,
        DsSpace.s8,
        DsSpace.s12,
        DsSpace.s8 + widget.bottomClearance,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: body,
    );
  }
}

/// Standalone B站评论面板内容（用于播放器/迷你条评论浮层）：按 `bvid` 解析
/// `aid`（缓存 `detail`），`aid` 未拿到前显示加载/重试而绝不发 `aid:0` 请求；
/// 自带 draft 生命周期与底部固定 `发送` 输入行，面板 `bottomClearance` 由
/// `AppPanel` 调用方传入避让播放条。
final class BiliSongCommentsPanel extends ConsumerStatefulWidget {
  const BiliSongCommentsPanel({
    required this.bvid,
    this.initialAid = 0,
    this.upMid = 0,
    this.cid = 0,
    this.showSummary = false,
    this.onSeek,
    super.key,
  });

  final String bvid;
  final int initialAid;
  final int upMid;
  final int cid;
  final bool showSummary;
  final ValueChanged<Duration>? onSeek;

  @override
  ConsumerState<BiliSongCommentsPanel> createState() => _BiliSongCommentsPanelState();
}

final class _BiliSongCommentsPanelState extends ConsumerState<BiliSongCommentsPanel> {
  final BiliCommentDraft _draft = BiliCommentDraft();

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final detailAsync = ref.watch(biliMusicDetailProvider(widget.bvid));
    final detail = detailAsync.value;
    final detailAid = detail?.aid ?? 0;
    final aid = detailAid > 0 ? detailAid : widget.initialAid;
    if (aid <= 0) {
      if (detailAsync.isLoading) return const Center(child: DsSpinner());
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.messageCircle),
          title: Text(t.bilimusic.loadFailed),
          description: detailAsync.hasError ? Text(vodFailureText(detailAsync.error)) : null,
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: () {
                invalidateBiliDetailCache(widget.bvid);
                ref.invalidate(biliMusicDetailProvider(widget.bvid));
              },
              child: Text(t.common.retry),
            ),
          ],
        ),
      );
    }
    final upMid = widget.upMid > 0 ? widget.upMid : (detail?.uploaderMid ?? 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: BiliCommentsList(
            aid: aid,
            draft: _draft,
            onReply: (comment, root) => setState(() {
              _draft
                ..replyComment = comment
                ..replyRoot = root
                ..error = null;
            }),
            upMid: upMid,
            cid: widget.cid,
            showSummary: widget.showSummary,
            onSeek: widget.onSeek,
          ),
        ),
        BiliCommentComposerBar(aid: aid, bvid: widget.bvid, draft: _draft),
      ],
    );
  }
}
