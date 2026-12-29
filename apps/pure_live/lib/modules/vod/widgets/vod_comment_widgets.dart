/// The comments floor the video page's rail and the season page share: the
/// two orders as words with the count at the row's end, the station's own
/// summary card where there is one, the floors with their replies, and the
/// composer at the bottom. A row reads the way the station lays its own
/// floor out — the author's face and name with their marks, the words with
/// the station's emoticons drawn as themselves, the pictures the comment
/// carries, when it was posted and from where, then the like, the reply and
/// the replies' count. The 楼中楼 a floor gathers opens in place, a page at
/// a time, and the composer answers the comment it was asked from.
library;

import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_sites/live_sites.dart' show LiveEmote;
import 'package:live_vod/live_vod.dart' show VodComment;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/room/chat/emotes/room_emotes.dart' show chatWordSpans;
import 'package:pure_live/modules/vod/social/vod_comment_replies.dart'
    show VodCommentRepliesController, vodCommentRepliesProvider;
import 'package:pure_live/modules/vod/social/vod_social.dart'
    show VodCommentsController, vodAccountProvider, vodCommentsProvider, vodWriteReadyProvider;
import 'package:pure_live/modules/vod/widgets/vod_app_login_dialog.dart' show showVodSignInPrompt;
import 'package:pure_live/modules/vod/widgets/vod_image_viewer.dart' show showVodImageViewer;
import 'package:pure_live/modules/vod/widgets/vod_summary_card.dart' show VodSummaryCard;
import 'package:pure_live/modules/vod/widgets/vod_watch_shell.dart' show VodRetryAlert;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart' show vodDateText;
import 'package:pure_live/shared/images/app_image_cache.dart' show cachedImage;
import 'package:pure_live/shared/network/failure_text.dart' show vodActionFailureText, vodFailureText;
import 'package:pure_live/shared/utils/audience_format.dart' show AudienceFormat;
import 'package:pure_live/shared/utils/avatar_initials.dart' show avatarInitials;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;

/// The most a comment may say, in the station's own count.
const int kVodCommentMaxLength = 1000;

/// The widest a single comment picture draws, and the widest a grid cell.
const double kVodPictureSingleMax = 220;
const double kVodPictureCellMax = 160;

/// The count past which the composer shows how much room is left.
const int kVodCommentCountFrom = 800;

/// The width a comment's verbs need to stand spelled out on one line, and
/// the text scale from which they drop their words however wide the column:
/// the narrowest rail cannot carry the three of them written out.
const double kVodCommentVerbsRoomyFrom = 260;
const double kVodCommentVerbsCompactFromScale = 1.3;

/// The comment a reply answers, and the floor it stands under.
typedef VodReplyTarget = ({VodComment comment, int root});

/// The comments under the archive [aid].
final class VodCommentsFloor extends ConsumerStatefulWidget {
  /// Draws the floor; [bvid] rides on a post for the station's own check,
  /// `cid` and `upMid` ask the summary card, `onSeek` moves the picture to
  /// one of its points.
  const VodCommentsFloor({
    required this.aid,
    required this.bvid,
    this.cid = 0,
    this.uploaderMid,
    this.showSummary = false,
    this.shrinkWrap = false,
    this.onSeek,
    super.key,
  });

  final int aid;
  final String bvid;
  final int cid;
  final int? uploaderMid;

  /// Whether the floor sizes to its content without its own scroll view —
  /// for embedding inside a page's single outer scroll document. The caller
  /// then owns pagination or bounds the number of rows shown.
  final bool shrinkWrap;

  /// Whether the station's summary card stands over the comments.
  final bool showSummary;

  /// Seeks the picture to a summary point; null leaves the card folded
  /// without its doors.
  final ValueChanged<Duration>? onSeek;

  @override
  ConsumerState<VodCommentsFloor> createState() => _VodCommentsFloorState();
}

final class _VodCommentsFloorState extends ConsumerState<VodCommentsFloor> {
  final TextEditingController _text = TextEditingController();
  final FocusNode _focus = FocusNode();
  VodReplyTarget? _replyTo;
  bool _composerOpen = false;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _text.addListener(_onText);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(vodCommentsProvider.notifier).open(widget.aid));
    });
  }

  @override
  void didUpdateWidget(covariant VodCommentsFloor oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The season page hands the same floor the next episode's id: the text
    // and the reply target belonged to the last episode's floors, and the
    // new id's are asked for once the frame is up.
    if (oldWidget.aid == widget.aid) return;
    _text.clear();
    _replyTo = null;
    _composerOpen = false;
    _error = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(vodCommentsProvider.notifier).open(widget.aid));
    });
  }

  void _onText() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _text.removeListener(_onText);
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _answer(VodComment comment, int root) {
    setState(() {
      _replyTo = (comment: comment, root: root);
      _composerOpen = true;
      _error = null;
    });
    _focus.requestFocus();
  }

  void _openComposer() {
    setState(() {
      _composerOpen = true;
      _error = null;
    });
    _focus.requestFocus();
  }

  void _closeComposer() {
    setState(() {
      _composerOpen = false;
      _replyTo = null;
      _error = null;
    });
    _focus.unfocus();
  }

  Future<void> _send() async {
    final message = _text.text.trim();
    if (message.isEmpty || _sending) return;
    final t = context.t;
    if (message.runes.length > kVodCommentMaxLength) {
      setState(() => _error = t.vod.commentTooLong);
      return;
    }
    final target = _replyTo;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(vodCommentsProvider.notifier)
          .post(
            widget.aid,
            message,
            root: target?.root ?? 0,
            parent: target?.comment.id ?? 0,
            bvid: widget.bvid,
            replyTo: target?.comment.author,
          );
      if (!mounted) return;
      _text.clear();
      setState(() {
        _sending = false;
        _replyTo = null;
        _composerOpen = false;
      });
      _focus.unfocus();
      showDsToast(context: context, title: t.vod.commentPosted, status: DsStatus.success);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = vodActionFailureText(error);
      });
    }
  }

  Future<void> _flip(int id) async {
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
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final state = ref.watch(vodCommentsProvider.select((comments) => comments[widget.aid]));
    final comments = state?.comments ?? const <VodComment>[];
    final loading = state?.loading ?? true;
    final controller = ref.read(vodCommentsProvider.notifier);
    // The count the comments endpoint reports — the station's own figure,
    // the replies under the floors in it; until the first page lands it
    // says nothing.
    final total = state?.total ?? 0;
    final empty = state != null && state.error == null && comments.isEmpty && !state.hasMore;
    final writable = ref.watch(vodWriteReadyProvider);
    final floorOpen = writable && state?.inputDisabled == false;
    final stationHint = state?.inputHint?.trim() ?? '';
    final placeholder = stationHint.isNotEmpty ? stationHint : t.vod.commentInputHint;
    final uploaderMid = widget.uploaderMid ?? state?.uploaderMid;
    final count = _text.text.runes.length;
    final canSend = count > 0 && count <= kVodCommentMaxLength && !_sending;
    final replyTo = _replyTo;
    final listPadding = EdgeInsetsDirectional.fromSTEB(DsSpace.s12, 0, DsSpace.s12, widget.shrinkWrap ? DsSpace.s12 : DsSpace.s24);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        VodCommentsSortRow(
          sort: state?.sort ?? VodCommentsController.sortHot,
          total: total,
          enabled: !loading,
          onPick: (sort) => unawaited(controller.setSort(widget.aid, sort)),
        ),
        if (widget.showSummary && widget.cid > 0)
          VodSummaryCard(
            aid: widget.aid,
            cid: widget.cid,
            upMid: uploaderMid ?? 0,
            onSeek: (at) {
              unawaited(HapticFeedback.selectionClick());
              widget.onSeek?.call(at);
            },
          ),
        if (state?.error case final failure? when comments.isEmpty)
          VodRetryAlert(
            title: t.vod.commentsFailed,
            description: vodFailureText(failure),
            announce: true,
            onRetry: () => unawaited(controller.retry(widget.aid)),
          )
        else if (loading && comments.isEmpty)
          const Padding(
            padding: EdgeInsetsDirectional.symmetric(vertical: DsSpace.s24),
            child: Center(child: DsSpinner(style: DsSpinnerStyle(size: 24))),
          )
        else if (empty)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: DsSpace.s4),
            child: Text(t.vod.commentsEmpty, style: theme.typography.body.copyWith(color: colors.textMuted)),
          )
        else ...[
          for (final (index, comment) in comments.indexed) ...[
            if (index > 0) const DsDivider(),
            VodCommentRow(
              aid: widget.aid,
              comment: comment,
              uploaderMid: uploaderMid,
              onReply: _answer,
              onLike: (id) => unawaited(_flip(id)),
              onDelete: (comment, root) => unawaited(_delete(comment, root: root)),
            ),
          ],
          if (state?.error case final failure?)
            VodRetryAlert(
              title: t.vod.commentsFailed,
              description: vodFailureText(failure),
              announce: true,
              onRetry: () => unawaited(controller.retry(widget.aid)),
            )
          else if (state?.hasMore ?? false)
            Center(
              child: loading
                  ? const Padding(
                      padding: EdgeInsetsDirectional.symmetric(vertical: DsSpace.s8),
                      child: DsSpinner(style: DsSpinnerStyle(size: 24)),
                    )
                  : DsButton(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      onPressed: () => unawaited(controller.loadMore(widget.aid)),
                      child: Text(t.vod.loadMore),
                    ),
            ),
        ],
      ],
    );
    final composer = !writable
        ? Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s4, DsSpace.s12, DsSpace.s8),
            child: DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              leading: const DsIcon(DsIcons.messageSquare, size: 16),
              onPressed: () => unawaited(showVodSignInPrompt(context)),
              child: Text(t.vod.commentSignInToPost),
            ),
          )
        : state != null && state.inputDisabled != false
            ? Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s4, DsSpace.s12, DsSpace.s8),
                child: Text(
                  stationHint.isNotEmpty ? stationHint : t.vod.commentClosed,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
              )
        : floorOpen && !_composerOpen
            ? _collapsedComposer(context, placeholder: placeholder)
            : floorOpen
                ? Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s4, DsSpace.s12, DsSpace.s8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: DsSpace.s6,
                      children: [
                        if (replyTo case final target?)
                          Row(
                            spacing: DsSpace.s4,
                            children: [
                              DsIcon(DsIcons.cornerDownRight, size: theme.sizes.iconXs, color: colors.accentText),
                              Expanded(
                                child: Text(
                                  t.vod.commentReplyTo(name: target.comment.author),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.typography.caption.copyWith(color: colors.accentText),
                                ),
                              ),
                              DsButton.icon(
                                variant: DsButtonVariant.ghost,
                                size: DsSize.sm,
                                icon: const DsIcon(DsIcons.x, size: 16),
                                semanticLabel: t.vod.commentCancelled,
                                onPressed: _sending ? null : _closeComposer,
                              ),
                            ],
                          ),
                        DsTextField.multiline(
                          controller: _text,
                          focusNode: _focus,
                          minLines: 2,
                          maxLines: 6,
                          placeholder: placeholder,
                          enabled: !_sending,
                          semanticLabel: t.vod.commentInputHint,
                        ),
                        Row(
                          children: [
                            if (count > kVodCommentCountFrom)
                              Text(
                                t.vod.commentCountLeft(count: count),
                                style: theme.typography.numeric(
                                  theme.typography.caption.copyWith(
                                    color: count > kVodCommentMaxLength ? colors.danger.text : colors.textSubtle,
                                  ),
                                ),
                              ),
                            const Spacer(),
                            DsButton(
                              variant: DsButtonVariant.primary,
                              size: DsSize.sm,
                              loading: _sending,
                              leading: const DsIcon(DsIcons.send, size: 16),
                              onPressed: canSend ? () => unawaited(_send()) : null,
                              child: Text(t.vod.commentSend),
                            ),
                          ],
                        ),
                        if (_error case final error?)
                          Text(error, style: theme.typography.caption.copyWith(color: colors.danger.text)),
                      ],
                    ),
                  )
                : const SizedBox.shrink();
    if (widget.shrinkWrap) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [Padding(padding: listPadding, child: content), composer],
      );
    }
    return Column(
      children: [
        Expanded(child: SingleChildScrollView(padding: listPadding, child: content)),
        composer,
      ],
    );
  }

  /// The composer folded to one line — the station's own "say something"
  /// strip, which grows into the field when pressed.
  Widget _collapsedComposer(BuildContext context, {required String placeholder}) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s4, DsSpace.s12, DsSpace.s8),
      child: DsPressable(
        semanticLabel: placeholder,
        onPressed: _openComposer,
        builder: (context, states, _) {
          final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
          return DsFocusRing(
            focused: states.contains(WidgetState.focused),
            borderRadius: BorderRadius.circular(theme.radii.control(36)),
            child: Container(
              height: 36,
              padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12),
              decoration: BoxDecoration(
                color: colors.control,
                borderRadius: BorderRadius.circular(theme.radii.control(18)),
                border: Border.all(color: lit ? colors.accent : colors.border),
              ),
              child: Row(
                spacing: DsSpace.s8,
                children: [
                  DsIcon(DsIcons.pencil, size: theme.sizes.iconSm, color: colors.textMuted),
                  Expanded(
                    child: Text(
                      placeholder,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.body.copyWith(color: colors.textMuted),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The comments floor's toolbar: the two orders the station reads its
/// comments in, as plain words — the station's own sort, the word in force
/// in the accent ink and the strong weight — and, at the row's end, the
/// count the endpoint reports.
final class VodCommentsSortRow extends StatelessWidget {
  /// Draws the toolbar.
  const VodCommentsSortRow({
    required this.sort,
    required this.total,
    required this.enabled,
    required this.onPick,
    super.key,
  });

  /// The order in force — one of [VodCommentsController]'s two.
  final int sort;

  /// The count the endpoint reported; zero says nothing.
  final int total;

  /// Whether the words answer: the floor's first read stands them down.
  final bool enabled;

  /// Reads the comments in the picked order.
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Row(
      children: [
        _SortWord(
          label: t.vod.commentsHot,
          selected: sort == VodCommentsController.sortHot,
          enabled: enabled,
          onPressed: () => onPick(VodCommentsController.sortHot),
        ),
        const SizedBox(width: DsSpace.s12),
        _SortWord(
          label: t.vod.commentsNew,
          selected: sort == VodCommentsController.sortNewest,
          enabled: enabled,
          onPressed: () => onPick(VodCommentsController.sortNewest),
        ),
        const Spacer(),
        if (total > 0)
          Text(
            t.vod.commentsCount(count: total),
            style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textSubtle)),
          ),
      ],
    );
  }
}

/// One order's word: the accent ink and the strong weight while it is the
/// order in force, the muted ink otherwise, the text ink under a pointer —
/// the station's own sort, drawn as words and not as a second control box
/// under the tab bar.
final class _SortWord extends StatelessWidget {
  const _SortWord({required this.label, required this.selected, required this.enabled, required this.onPressed});

  /// The word itself.
  final String label;

  /// Whether this is the order in force.
  final bool selected;

  /// Whether the word answers.
  final bool enabled;

  /// Picks this order.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsPressable(
      semanticLabel: label,
      selected: selected,
      onPressed: enabled ? onPressed : null,
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return DsFocusRing(
          focused: states.contains(WidgetState.focused),
          borderRadius: BorderRadius.circular(theme.radii.control(8)),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(vertical: DsSpace.s6),
            child: Text(
              label,
              style: theme.typography.body.copyWith(
                color: selected
                    ? colors.accentText
                    : lit
                    ? colors.text
                    : colors.textMuted,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// One comment — a floor, or a reply under one. The marks beside the name
/// (the uploader, a pinned floor, the viewer's own word), the words with the
/// station's emoticons, the pictures, the when-and-where line, and the
/// verbs: the like, the reply, and — on a floor — the walk into its replies.
final class VodCommentRow extends ConsumerStatefulWidget {
  /// Draws [comment]; `onLike` flips the viewer's like of the comment `id`,
  /// `onReply` opens the composer on it, `onDelete` takes the viewer's own
  /// word away. A reply row carries its floor's id in [root].
  const VodCommentRow({
    required this.aid,
    required this.comment,
    required this.onReply,
    required this.onLike,
    required this.onDelete,
    this.uploaderMid,
    this.root = 0,
    this.nested = false,
    this.inThread = false,
    super.key,
  });

  final int aid;
  final VodComment comment;
  final int? uploaderMid;

  /// The floor's id when this is a reply; 0 for a floor.
  final int root;

  /// Whether the row is drawn as a reply under a floor — the smaller face,
  /// the tighter rhythm.
  final bool nested;

  /// Whether the row comes from the expanded walk rather than the floor's
  /// own previews: the walk owns its like and its removal.
  final bool inThread;

  final void Function(VodComment comment, int root) onReply;
  final ValueChanged<int> onLike;
  final void Function(VodComment comment, int root) onDelete;

  @override
  ConsumerState<VodCommentRow> createState() => _VodCommentRowState();
}

final class _VodCommentRowState extends ConsumerState<VodCommentRow> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final comment = widget.comment;
    final nested = widget.nested;
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final writable = ref.watch(vodWriteReadyProvider);
    final myMid = ref.watch(vodAccountProvider.select((account) => account.value?.mid));
    final isMine = myMid != null && comment.mid == myMid;
    final up = widget.uploaderMid;
    final isUp = comment.isUp || (up != null && comment.mid == up);
    final liked = comment.liked == true;
    final likes = comment.likeCount ?? 0;
    final replies = comment.replyCount ?? 0;
    final messageStyle = theme.typography.body.copyWith(color: colors.text);
    // The station hands each emoticon's picture over with the comment; the
    // bundled atlas paints what it knows of the rest, and a code neither
    // carries stays exactly as written.
    final emotes = [for (final entry in comment.emotes.entries) LiveEmote.of(code: entry.key, url: entry.value)];
    final where = [
      if (comment.createdAt case final at?) vodDateText(at),
      comment.location,
    ].where((part) => part.trim().isNotEmpty).join(' · ');
    final avatar = comment.avatar;
    final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
    return Padding(
      padding: EdgeInsetsDirectional.symmetric(vertical: nested ? DsSpace.s6 : DsSpace.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DsSpace.s8,
        children: [
          DsAvatar(
            initials: avatarInitials(comment.author),
            image: avatar == null || avatar.isEmpty ? null : cachedImage(avatar, policy: ImageCachePolicies.userAvatar),
            size: nested ? DsSize.xs : DsSize.sm,
            toneIndex: DsAvatar.toneFor(comment.author),
            semanticLabel: comment.author,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DsSpace.s4,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: DsSpace.s4,
                        runSpacing: DsSpace.s3,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            comment.author,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: (isUp ? theme.typography.bodyStrong : theme.typography.labelStrong).copyWith(
                              color: isUp ? colors.accentText : colors.text,
                            ),
                          ),
                          if (isUp) _mark(t.vod.up, DsStatus.info, theme),
                          if (comment.isTop) _mark(t.vod.commentPinned, DsStatus.warning, theme),
                          if (isMine) _mark(t.vod.commentMe, DsStatus.neutral, theme),
                          if (comment.upLiked)
                            DsBadge(
                              label: Text(t.vod.commentUpLiked),
                              dot: false,
                              icon: DsIcon(DsIcons.thumbsUp, size: 12, color: colors.accentText),
                              style: _markStyle(theme),
                            ),
                        ],
                      ),
                    ),
                    if (isMine && writable)
                      DsTooltip(
                        message: t.vod.commentDelete,
                        excludeFromSemantics: true,
                        child: DsButton.icon(
                          variant: DsButtonVariant.ghost,
                          size: DsSize.xs,
                          icon: const DsIcon(DsIcons.trash2, size: 14),
                          semanticLabel: t.vod.commentDelete,
                          onPressed: () => widget.onDelete(comment, widget.root),
                        ),
                      ),
                  ],
                ),
                if (comment.replyTo case final name? when name.trim().isNotEmpty)
                  // A reply inside the walk names whom it answers.
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${t.vod.commentReply} @$name：',
                          style: messageStyle.copyWith(color: colors.accentText),
                        ),
                        ...chatWordSpans(
                          comment.message,
                          messageStyle,
                          (messageStyle.fontSize ?? 14) * 1.2,
                          emotes: emotes,
                        ),
                      ],
                    ),
                  )
                else
                  Text.rich(
                    TextSpan(
                      children: chatWordSpans(
                        comment.message,
                        messageStyle,
                        (messageStyle.fontSize ?? 14) * 1.2,
                        emotes: emotes,
                      ),
                    ),
                  ),
                if (comment.pictures.isNotEmpty) _Pictures(urls: comment.pictures),
                if (where.isNotEmpty)
                  Text(
                    where,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: colors.textSubtle),
                  ),
                // The verbs stand on one line where the column spells them
                // out — the reply door at the line's end, the station's own
                // seat for it. On a narrow rail or at a large text scale they
                // keep their icons and their counts and wrap instead of
                // clipping (the action row's own rule).
                LayoutBuilder(
                  builder: (context, constraints) {
                    final roomy =
                        constraints.maxWidth >= kVodCommentVerbsRoomyFrom && scale < kVodCommentVerbsCompactFromScale;
                    final like = writable
                        ? DsPressable(
                            semanticLabel: likes > 0 ? '${t.vod.likes} ${AudienceFormat.format(likes)}' : t.vod.likes,
                            selected: liked ? true : null,
                            onPressed: () => widget.onLike(comment.id),
                            builder: (context, states, _) {
                              final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                              final tone = liked
                                  ? colors.accentText
                                  : lit
                                  ? colors.text
                                  : colors.textSubtle;
                              return _Verb(
                                icon: DsIcons.thumbsUp,
                                text: likes > 0 ? AudienceFormat.format(likes) : null,
                                tone: tone,
                              );
                            },
                          )
                        : likes > 0
                        ? _Verb(icon: DsIcons.thumbsUp, text: AudienceFormat.format(likes), tone: colors.textSubtle)
                        : null;
                    final reply = writable
                        ? DsPressable(
                            semanticLabel: '${t.vod.commentReply} ${comment.author}',
                            onPressed: () => widget.onReply(comment, widget.root > 0 ? widget.root : comment.id),
                            builder: (context, states, _) {
                              final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                              return _Verb(
                                icon: DsIcons.reply,
                                text: roomy ? t.vod.commentReply : null,
                                tone: lit ? colors.text : colors.textSubtle,
                              );
                            },
                          )
                        : null;
                    final door = nested || replies <= 0
                        ? null
                        : DsPressable(
                            semanticLabel: t.vod.commentReplyCount(count: replies),
                            selected: _expanded ? true : null,
                            onPressed: () {
                              unawaited(HapticFeedback.selectionClick());
                              setState(() => _expanded = !_expanded);
                            },
                            builder: (context, states, _) {
                              final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                              return _Verb(
                                icon: _expanded ? DsIcons.chevronUp : DsIcons.chevronDown,
                                text: roomy ? t.vod.commentReplyCount(count: replies) : '$replies',
                                tone: _expanded || lit ? colors.accentText : colors.textSubtle,
                              );
                            },
                          );
                    if (!roomy) {
                      return Wrap(spacing: DsSpace.s12, runSpacing: DsSpace.s4, children: [?like, ?reply, ?door]);
                    }
                    return Row(
                      children: [
                        ?like,
                        if (like != null && reply != null) const SizedBox(width: DsSpace.s12),
                        ?reply,
                        const Spacer(),
                        ?door,
                      ],
                    );
                  },
                ),
                if (!nested)
                  _ReplyThread(
                    aid: widget.aid,
                    floor: comment,
                    uploaderMid: widget.uploaderMid,
                    expanded: _expanded,
                    onReply: widget.onReply,
                    onLike: widget.onLike,
                    onDelete: widget.onDelete,
                    onCollapse: () => setState(() => _expanded = false),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// One of the small marks beside a name.
  Widget _mark(String label, DsStatus status, DsThemeData theme) =>
      DsBadge(label: Text(label), status: status, dot: false, style: _markStyle(theme));
}

/// The mark's own size: a name line is not a card's head.
DsBadgeStyle _markStyle(DsThemeData theme) => DsBadgeStyle(
  height: 18,
  padding: const EdgeInsets.symmetric(horizontal: DsSpace.s6),
  textStyle: theme.typography.fieldLabel.copyWith(fontSize: 11),
);

/// Flips the viewer's like of a reply inside an expanded walk.
Future<void> _flipReplyLike(BuildContext context, VodCommentRepliesController controller, VodComment reply) async {
  try {
    await controller.toggleLike(reply);
  } on Object catch (error) {
    if (!context.mounted) return;
    showDsToast(context: context, title: vodActionFailureText(error), status: DsStatus.danger);
  }
}

/// Asks, then takes the viewer's own reply out of an expanded walk.
Future<void> _takeReply(BuildContext context, VodCommentRepliesController controller, VodComment reply) async {
  final t = context.t;
  final confirmed = await showAppConfirm(
    context: context,
    title: t.vod.commentDeleteConfirmTitle,
    description: t.vod.commentDeleteConfirmDesc,
    confirmLabel: t.vod.commentDelete,
    destructive: true,
  );
  if (!confirmed || !context.mounted) return;
  try {
    await controller.delete(reply);
    if (!context.mounted) return;
    showDsToast(context: context, title: t.vod.commentDeleted, status: DsStatus.success);
  } on Object catch (error) {
    if (!context.mounted) return;
    showDsToast(context: context, title: vodActionFailureText(error), status: DsStatus.danger);
  }
}

/// One verb of a row's line: its glyph and, when it has one, its word.
final class _Verb extends StatelessWidget {
  const _Verb({required this.icon, required this.tone, this.text});

  final DsIconData icon;
  final Color tone;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: DsSpace.s4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: DsSpace.s4,
        children: [
          DsIcon(icon, size: theme.sizes.iconXs, color: tone),
          if (text case final text?)
            Text(text, style: theme.typography.numeric(theme.typography.caption.copyWith(color: tone))),
        ],
      ),
    );
  }
}

/// The pictures a comment carries: one big, several in a grid; each opens
/// the full-screen viewer at itself.
final class _Pictures extends StatelessWidget {
  const _Pictures({required this.urls});

  final List<String> urls;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final count = urls.length;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final one = count == 1;
        final columns = one ? 1 : (count == 4 ? 2 : 3);
        final cell = (width - DsSpace.s4 * (columns - 1)) / columns;
        final side = one ? math.min(width, kVodPictureSingleMax) : math.min(cell, kVodPictureCellMax);
        return Wrap(
          spacing: DsSpace.s4,
          runSpacing: DsSpace.s4,
          children: [
            for (final (index, url) in urls.indexed)
              DsPressable(
                semanticLabel: context.t.vod.pictureNumber(index: index + 1, total: count),
                onPressed: () => unawaited(showVodImageViewer(context, urls: urls, initial: index)),
                builder: (context, states, _) => ClipRRect(
                  borderRadius: BorderRadius.circular(theme.radii.control(8)),
                  child: SizedBox(
                    width: side,
                    height: one ? side * 3 / 4 : side,
                    child: Image(
                      image: cachedImage(url, width: 480),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stack) => ColoredBox(
                        color: colors.control,
                        child: Center(child: DsIcon(DsIcons.images, color: colors.textSubtle)),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The replies a floor gathers: folded, the few the answer previewed under
/// it; expanded, the walk's own pages under a line that folds them again.
final class _ReplyThread extends ConsumerWidget {
  const _ReplyThread({
    required this.aid,
    required this.floor,
    required this.expanded,
    required this.onReply,
    required this.onLike,
    required this.onDelete,
    required this.onCollapse,
    this.uploaderMid,
  });

  final int aid;
  final VodComment floor;
  final int? uploaderMid;
  final bool expanded;
  final void Function(VodComment comment, int root) onReply;
  final ValueChanged<int> onLike;
  final void Function(VodComment comment, int root) onDelete;
  final VoidCallback onCollapse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final floor = this.floor;
    final root = floor.id;
    if (!expanded) {
      if (floor.previews.isEmpty) return const SizedBox.shrink();
      return Container(
        margin: const EdgeInsetsDirectional.only(top: DsSpace.s3),
        padding: const EdgeInsetsDirectional.all(DsSpace.s8),
        decoration: BoxDecoration(color: colors.control, borderRadius: BorderRadius.circular(theme.radii.control(8))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, reply) in floor.previews.indexed) ...[
              if (index > 0) const DsDivider(),
              VodCommentRow(
                aid: aid,
                comment: reply,
                uploaderMid: uploaderMid,
                root: root,
                nested: true,
                onReply: onReply,
                onLike: onLike,
                onDelete: onDelete,
              ),
            ],
          ],
        ),
      );
    }
    final walk = ref.watch(vodCommentRepliesProvider(aid, root));
    final controller = ref.read(vodCommentRepliesProvider(aid, root).notifier);
    // The first open reads the first page; the walk keeps its own state for
    // as long as the expansion stands.
    if (!walk.loaded && !walk.loading && walk.error == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) unawaited(controller.open(uploaderMid: uploaderMid));
      });
    }
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: DsSpace.s3, start: DsSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s4,
        children: [
          if (walk.loading && walk.replies.isEmpty)
            const Padding(
              padding: EdgeInsetsDirectional.symmetric(vertical: DsSpace.s12),
              child: Center(child: DsSpinner(style: DsSpinnerStyle(size: 20))),
            )
          else if (walk.error case final failure?)
            VodRetryAlert(
              title: t.vod.commentRepliesFailed,
              description: vodFailureText(failure),
              onRetry: () => unawaited(controller.retry()),
            )
          else if (walk.replies.isEmpty)
            Text(t.vod.commentRepliesEmpty, style: theme.typography.caption.copyWith(color: colors.textMuted))
          else ...[
            for (final (index, reply) in walk.replies.indexed) ...[
              if (index > 0) const DsDivider(),
              VodCommentRow(
                aid: aid,
                comment: reply,
                uploaderMid: uploaderMid,
                root: root,
                nested: true,
                inThread: true,
                onReply: onReply,
                onLike: (_) => unawaited(_flipReplyLike(context, controller, reply)),
                onDelete: (comment, _) => unawaited(_takeReply(context, controller, comment)),
              ),
            ],
            if (walk.hasMore)
              Center(
                child: walk.loading
                    ? const Padding(
                        padding: EdgeInsetsDirectional.symmetric(vertical: DsSpace.s8),
                        child: DsSpinner(style: DsSpinnerStyle(size: 20)),
                      )
                    : DsButton(
                        variant: DsButtonVariant.ghost,
                        size: DsSize.sm,
                        onPressed: () => unawaited(controller.loadMore()),
                        child: Text(t.vod.loadMore),
                      ),
              ),
          ],
          DsPressable(
            semanticLabel: t.vod.commentCollapseReplies,
            onPressed: onCollapse,
            builder: (context, states, _) {
              final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
              return Padding(
                padding: const EdgeInsetsDirectional.symmetric(vertical: DsSpace.s4),
                child: _Verb(
                  icon: DsIcons.chevronUp,
                  text: t.vod.commentCollapseReplies,
                  tone: lit ? colors.text : colors.textSubtle,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
