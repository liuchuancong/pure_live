part of 'room_chat.dart';

/// The chat composer: the field and the send button, only when the room's
/// chat accepts a posted message; a failure toasts, a success clears the
/// field.
final class RoomChatComposer extends ConsumerStatefulWidget {
  const RoomChatComposer({this.immersive = false, this.maxHeight, this.onEmotesChanged, super.key});

  final bool immersive;
  final double? maxHeight;
  final ValueChanged<bool>? onEmotesChanged;

  @override
  ConsumerState<RoomChatComposer> createState() => _RoomChatComposerState();
}

final class _RoomChatComposerState extends ConsumerState<RoomChatComposer> {
  final TextEditingController _field = TextEditingController();

  /// The emote panel: open until the viewer closes it — a picker that shut
  /// itself after every face would make a run of them impossible.
  bool _emotesOpen = false;

  /// A send is in flight: the key goes dark so a double press cannot post
  /// the same danmaku twice.
  bool _sending = false;

  /// The room the draft belongs to, tracked so a room switch parks the old
  /// room's line under its own key instead of carrying it toward the wrong
  /// send key (the same identity mark the panel's unread badge keeps).
  String _draftRoomKey = '';

  /// The draft store, captured while the body is alive: `ref` is refused by
  /// the time dispose runs (the room switcher's own capture rule), and the
  /// park below must not throw past the field's own disposal. Assigned in
  /// [initState], not lazily — a `late final` initializer would first run
  /// at this field's only other read, the dispose below, which is exactly
  /// the read it exists to avoid.
  late final RoomChatDraftMemory _draftMemory;

  /// Parks [key]'s draft and loads the one parked for the room now showing:
  /// a tab switch rebuilds this state (dispose → initState), and a room
  /// switch runs through the build check below — both hand the viewer back
  /// the line they were typing.
  void _swapDraft(String key) {
    final memory = ref.read(roomChatDraftMemoryProvider);
    if (_draftRoomKey.isNotEmpty) {
      memory
        ..roomKey = _draftRoomKey
        ..text = _field.text
        ..emotesOpen = _emotesOpen;
    }
    _draftRoomKey = key;
    bool openChanged;
    if (memory.roomKey == key) {
      final hadText = memory.text;
      _field.text = hadText;
      if (hadText.isNotEmpty) _field.selection = TextSelection.collapsed(offset: hadText.length);
      openChanged = _emotesOpen != memory.emotesOpen;
      _emotesOpen = memory.emotesOpen;
    } else {
      _field.clear();
      openChanged = _emotesOpen;
      _emotesOpen = false;
    }
    if (openChanged && widget.onEmotesChanged != null) {
      // The host's reserved-height bookkeeping is a setState away: the word
      // goes out after the frame, never mid-build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onEmotesChanged?.call(_emotesOpen);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _draftMemory = ref.read(roomChatDraftMemoryProvider);
    _swapDraft(ref.read(roomProvider).room?.ref.identityKey ?? '');
    final onEmotesChanged = widget.onEmotesChanged;
    if (onEmotesChanged != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) onEmotesChanged(_emotesOpen);
      });
    }
  }

  void _toggleEmotes() {
    setState(() => _emotesOpen = !_emotesOpen);
    widget.onEmotesChanged?.call(_emotesOpen);
  }

  @override
  void dispose() {
    // Leaving the tab (or the column) parks the draft; the next composer
    // for the same room picks it up in its initState. The store was
    // captured while alive — a dispose-time `ref.read` would throw before
    // the field's own disposal (the capture rule above).
    _draftMemory
      ..roomKey = _draftRoomKey
      ..text = _field.text
      ..emotesOpen = _emotesOpen;
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    // The chat's standing, watched: watching `.notifier` never re-fires,
    // so a composer built while the handshake was still connecting would
    // sit the whole visit out. Connected means the sending session is in —
    // the session lands before the status is published.
    final chat = ref.watch(roomProvider.select((room) => room.chat));
    // A room switch while this composer is alive (the panel is const, so the
    // state survives it) hands the draft over per room — the sentence typed
    // for the room that left must not sit in front of this room's send key.
    final roomKey = ref.watch(roomProvider.select((room) => room.room?.ref.identityKey)) ?? '';
    if (roomKey != _draftRoomKey) _swapDraft(roomKey);
    final connected = chat.status == RoomChatStatus.connected;
    final canSend = connected && ref.read(roomProvider.notifier).canSendDanmaku;
    // A platform without chat at all has no composer. A transient handshake
    // does get to take the viewer's half-typed line: connecting and failed
    // keep the field up — input and send off, one quiet line saying why —
    // so a reconnect hands the draft back instead of an empty box.
    if (chat.status == RoomChatStatus.unsupported) return const SizedBox.shrink();
    if (connected && !canSend) return const SizedBox.shrink();
    final listening = canSend;
    final waiting = switch (chat.status) {
      RoomChatStatus.connecting => t.room.chatConnecting,
      RoomChatStatus.failed => t.room.chatFailedTitle,
      _ => null,
    };
    final fieldStyle = widget.immersive
        ? DsTextFieldStyle(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12),
            background: OnVideoColors.chipFill,
            borderColor: OnVideoColors.edge,
            borderRadius: const BorderRadius.all(Radius.circular(DsRadii.pill)),
            foreground: OnVideoColors.foreground,
            placeholderColor: OnVideoColors.inkSubtle,
            iconColor: OnVideoColors.iconOnChip,
            caretColor: OnVideoColors.foreground,
            selectionColor: OnVideoColors.held,
            textStyle: theme.typography.caption,
            counterStyle: theme.typography.caption.copyWith(fontSize: 0, height: 0, color: OnVideoColors.clear),
            counterOverStyle: theme.typography.caption.copyWith(fontSize: 0, height: 0, color: OnVideoColors.clear),
            counterGap: 0,
            focused: const DsTextFieldStyle(borderColor: OnVideoColors.foreground),
          )
        : const DsTextFieldStyle(borderRadius: BorderRadius.all(Radius.circular(DsRadii.pill)));
    final emoteButton = widget.immersive
        ? PlayerBarButton(
            icon: DsIcons.smile,
            label: t.room.emotes,
            selected: _emotesOpen,
            size: DsTheme.sizesOf(context).minTapTarget,
            onPressed: _toggleEmotes,
          )
        : DsTooltip(
            message: t.room.emotes,
            excludeFromSemantics: true,
            child: DsButton.icon(
              variant: _emotesOpen ? DsButtonVariant.secondary : DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticLabel: t.room.emotes,
              onPressed: _toggleEmotes,
              icon: const DsIcon(DsIcons.smile, size: 16),
            ),
          );
    // The send key answers the field: blank text leaves it disabled instead
    // of taking a tap that silently does nothing.
    final sendButton = ValueListenableBuilder<TextEditingValue>(
      valueListenable: _field,
      builder: (context, value, _) {
        final sendable = listening && value.text.trim().isNotEmpty && !_sending;
        return widget.immersive
            ? PlayerBarButton(
                icon: DsIcons.send,
                label: t.room.send,
                size: DsTheme.sizesOf(context).minTapTarget,
                onPressed: sendable ? () => unawaited(_send(value.text)) : null,
              )
            : DsButton(onPressed: sendable ? () => unawaited(_send(value.text)) : null, child: Text(t.room.send));
      },
    );
    // The TV branch is the settings dialogs' rule: a live TextField eats the
    // remote's arrow keys and may never raise a soft keyboard (the
    // TvInputField contract) — and the TV theater's chat column reaches this
    // field like every other surface's input.
    final tv = ref.watch(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv;
    final field = tv
        ? TvInputField(
            controller: _field,
            // The display absorbs the pointer on other surfaces; the remote
            // never touches it, so `enabled` carries the disconnected state
            // instead — the draft still parks, the edit step stays shut.
            enabled: listening,
            clearable: true,
            placeholder: t.room.sendHint,
            semanticLabel: t.room.sendHint,
            maxLength: 100,
            onSubmitted: listening ? (word) => unawaited(_send(word)) : null,
          )
        : DsTextField(
            controller: _field,
            // The TV branch's word: `enabled` carries the disconnected state
            // off TV too — AbsorbPointer only stops the pointer, and a
            // keyboard/remote walk would still land in the field and edit a
            // "disconnected" draft.
            enabled: listening,
            clearable: true,
            placeholder: t.room.sendHint,
            maxLength: 100,
            onSubmitted: listening ? (word) => unawaited(_send(word)) : null,
            style: fieldStyle,
          );
    final row = Row(
      spacing: DsSpace.s8,
      children: [
        Expanded(
          // Disconnected, the field holds its draft and takes nothing: the
          // row absorbs the pointers until the session is back.
          child: AbsorbPointer(absorbing: !listening, child: field),
        ),
        emoteButton,
        sendButton,
      ],
    );
    final emotePanel = RoomEmotePanel(onPick: _insertEmote, immersive: widget.immersive);
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      // A host that caps this composer (a short chat column) leaves less
      // than the panel's intrinsic 180, and only a flex child gives it back.
      children: [
        if (_emotesOpen) Flexible(child: emotePanel),
        if (waiting != null)
          Text(waiting, style: DsTheme.of(context).typography.overline.copyWith(color: colors.textSubtle)),
        row,
      ],
    );
    if (widget.immersive) {
      return PlayerGlassPill(
        child: Padding(padding: const EdgeInsets.all(DsSpace.s4), child: body),
      );
    }
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s12),
      child: body,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: widget.maxHeight == null
          ? content
          : ConstrainedBox(
              constraints: BoxConstraints(maxHeight: widget.maxHeight!),
              child: content,
            ),
    );
  }

  /// Puts an emote's code where the caret is — or at the line's end when the
  /// field has no say about a caret — and leaves the typing position there.
  void _insertEmote(String code) {
    final text = _field.text;
    final selection = _field.selection;
    final start = selection.start < 0 || selection.start > text.length ? text.length : selection.start;
    final end = selection.end < 0 || selection.end > text.length ? text.length : selection.end;
    _field.value = TextEditingValue(
      text: text.replaceRange(start, end, code),
      selection: TextSelection.collapsed(offset: start + code.length),
    );
  }

  Future<void> _send(String word) async {
    if (word.trim().isEmpty || _sending) return;
    // One round trip at a time: the platform would happily take a double
    // send as two identical danmaku, and the local echo would follow suit.
    setState(() => _sending = true);
    final failure = await ref.read(roomProvider.notifier).sendDanmaku(word);
    if (!mounted) return;
    setState(() => _sending = false);
    if (failure == null) {
      _field.clear();
    } else {
      // The controller answers in its own vocabulary: a capability gap and a
      // stranger's exception travel as codes, said in words here; a platform
      // refusal is the platform's own sentence and quotes as-is.
      final description = switch (failure) {
        'cannot send' => context.t.room.sendUnavailable,
        'send-failed' => context.t.room.sendFailedGeneric,
        _ => failure,
      };
      showDsToast(context: context, title: context.t.room.sendFailed, description: description);
    }
  }
}

/// The emote panel: this room's own emoticons first (what the talk
/// has already used), then the bundled sheet's, every face drawn through the
/// same parser the lines use — one the chat cannot draw is one the panel does
/// not offer. A pick puts its code in the field and the panel stays up.
final class RoomEmotePanel extends ConsumerStatefulWidget {
  const RoomEmotePanel({required this.onPick, this.immersive = false, super.key});

  final ValueChanged<String> onPick;
  final bool immersive;

  @override
  ConsumerState<RoomEmotePanel> createState() => RoomEmotePanelState();
}

final class RoomEmotePanelState extends ConsumerState<RoomEmotePanel> {
  /// The bundled sheet's emoticon texts; read once, after the first build.
  List<String> _atlasCodes = const [];

  @override
  void initState() {
    super.initState();
    unawaited(
      emojiAtlasCodes().then((codes) {
        if (mounted) setState(() => _atlasCodes = codes);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final emotes = ref.watch(chatSeenEmotesProvider);
    // One tile per face: the codes a room's messages carry are the same
    // keys the bundled atlas spells, so the naive concat drew the same
    // emoticon twice (the renderer itself prefers the atlas per word —
    // chatWordSpans — the picker listing should read the same way).
    final seen = <String>{};
    final faces = [for (final emote in emotes) emote.code, ..._atlasCodes].where(seen.add).toList();
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Container(
      constraints: const BoxConstraints(maxHeight: 180),
      padding: const EdgeInsets.all(DsSpace.s8),
      decoration: BoxDecoration(
        color: widget.immersive ? OnVideoColors.menuPlate : colors.surface,
        borderRadius: BorderRadius.circular(theme.radii.card),
        border: Border.all(color: widget.immersive ? OnVideoColors.edge : colors.border),
      ),
      child: faces.isEmpty
          ? Center(
              child: Text(
                t.room.emotesEmpty,
                style: theme.typography.caption.copyWith(
                  color: widget.immersive ? OnVideoColors.inkMuted : colors.textMuted,
                ),
              ),
            )
          : SingleChildScrollView(
              child: Wrap(
                spacing: DsSpace.s4,
                runSpacing: DsSpace.s4,
                children: [for (final code in faces) _EmoteTile(code: code, emotes: emotes, onPick: widget.onPick)],
              ),
            ),
    );
  }
}

/// One face the panel offers: the emoticon drawn at the line's own size, its
/// code the pick.
final class _EmoteTile extends StatelessWidget {
  const _EmoteTile({required this.code, required this.emotes, required this.onPick});

  final String code;
  final List<LiveEmote> emotes;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsPressable(
      semanticLabel: code,
      onPressed: () => onPick(code),
      builder: (context, states, _) => Container(
        height: 40,
        width: 48,
        alignment: Alignment.center,
        decoration: DsBoxDecoration(
          color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused) ? colors.hover : null,
          borderRadius: theme.radii.controlCorners(null, theme.sizes.sm),
        ),
        child: RichText(
          maxLines: 1,
          text: TextSpan(children: chatWordSpans(code, theme.typography.caption, 22, emotes: emotes)),
        ),
      ),
    );
  }
}
