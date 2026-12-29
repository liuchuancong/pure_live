// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The chat list, on its own controller: a busy room's messages land many
/// times a second, and a chat line should never rebuild the player surface
/// beside it. The room controller feeds it; the page reads only this.
///
/// The lines change at once, and the listeners hear of it at most once a
/// frame (the reference's ChatFeed: a busy room speaks two hundred lines a
/// second, and the whole room page used to hear of each one). Of the
/// [kRoomChatLimit] lines it keeps, at most [kRoomChatGiftLimit] may be gift
/// lines — a busy room's gifts do not push the talk out (the reference's
/// D07.1) — and at most [kRoomGiftLinesPerSecond] new gift lines start a
/// second, a valuable one getting its line all the same.

@ProviderFor(RoomChatController)
final roomChatProvider = RoomChatControllerProvider._();

/// The chat list, on its own controller: a busy room's messages land many
/// times a second, and a chat line should never rebuild the player surface
/// beside it. The room controller feeds it; the page reads only this.
///
/// The lines change at once, and the listeners hear of it at most once a
/// frame (the reference's ChatFeed: a busy room speaks two hundred lines a
/// second, and the whole room page used to hear of each one). Of the
/// [kRoomChatLimit] lines it keeps, at most [kRoomChatGiftLimit] may be gift
/// lines — a busy room's gifts do not push the talk out (the reference's
/// D07.1) — and at most [kRoomGiftLinesPerSecond] new gift lines start a
/// second, a valuable one getting its line all the same.
final class RoomChatControllerProvider
    extends $NotifierProvider<RoomChatController, List<LiveMessage>> {
  /// The chat list, on its own controller: a busy room's messages land many
  /// times a second, and a chat line should never rebuild the player surface
  /// beside it. The room controller feeds it; the page reads only this.
  ///
  /// The lines change at once, and the listeners hear of it at most once a
  /// frame (the reference's ChatFeed: a busy room speaks two hundred lines a
  /// second, and the whole room page used to hear of each one). Of the
  /// [kRoomChatLimit] lines it keeps, at most [kRoomChatGiftLimit] may be gift
  /// lines — a busy room's gifts do not push the talk out (the reference's
  /// D07.1) — and at most [kRoomGiftLinesPerSecond] new gift lines start a
  /// second, a valuable one getting its line all the same.
  RoomChatControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roomChatProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$roomChatControllerHash();

  @$internal
  @override
  RoomChatController create() => RoomChatController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<LiveMessage> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<LiveMessage>>(value),
    );
  }
}

String _$roomChatControllerHash() =>
    r'cb9f7972fe3c39c8ff606755893b1b0030a3e9dd';

/// The chat list, on its own controller: a busy room's messages land many
/// times a second, and a chat line should never rebuild the player surface
/// beside it. The room controller feeds it; the page reads only this.
///
/// The lines change at once, and the listeners hear of it at most once a
/// frame (the reference's ChatFeed: a busy room speaks two hundred lines a
/// second, and the whole room page used to hear of each one). Of the
/// [kRoomChatLimit] lines it keeps, at most [kRoomChatGiftLimit] may be gift
/// lines — a busy room's gifts do not push the talk out (the reference's
/// D07.1) — and at most [kRoomGiftLinesPerSecond] new gift lines start a
/// second, a valuable one getting its line all the same.

abstract class _$RoomChatController extends $Notifier<List<LiveMessage>> {
  List<LiveMessage> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<LiveMessage>, List<LiveMessage>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<LiveMessage>, List<LiveMessage>>,
              List<LiveMessage>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The room's hint channel: the controller has no context to toast with, so
/// it pushes here and the visible page shows it.

@ProviderFor(RoomHintController)
final roomHintProvider = RoomHintControllerProvider._();

/// The room's hint channel: the controller has no context to toast with, so
/// it pushes here and the visible page shows it.
final class RoomHintControllerProvider
    extends $NotifierProvider<RoomHintController, RoomHint?> {
  /// The room's hint channel: the controller has no context to toast with, so
  /// it pushes here and the visible page shows it.
  RoomHintControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roomHintProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$roomHintControllerHash();

  @$internal
  @override
  RoomHintController create() => RoomHintController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RoomHint? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RoomHint?>(value),
    );
  }
}

String _$roomHintControllerHash() =>
    r'eb58fc8f528320b796198563a550220fc5ea0e12';

/// The room's hint channel: the controller has no context to toast with, so
/// it pushes here and the visible page shows it.

abstract class _$RoomHintController extends $Notifier<RoomHint?> {
  RoomHint? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<RoomHint?, RoomHint?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<RoomHint?, RoomHint?>,
              RoomHint?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The login notice the chat column wears.
///
/// Not a toast: a viewer who is watching the picture when the room says "your
/// cookie is dead" has usually missed the toast by the time they look back at
/// the chat, and the fix — a minute at the sign-in page — is worth more than
/// the second a toast stays up. The reference keeps a bar above the list for
/// the same reason. It is set where the room can actually tell (a refused
/// Twitch cookie, a Bilibili socket that only sees masked names) and it goes
/// away on its own when the next connection stops looking like that, so an
/// old complaint cannot outlive the login that caused it.

@ProviderFor(RoomChatNoticeController)
final roomChatNoticeProvider = RoomChatNoticeControllerProvider._();

/// The login notice the chat column wears.
///
/// Not a toast: a viewer who is watching the picture when the room says "your
/// cookie is dead" has usually missed the toast by the time they look back at
/// the chat, and the fix — a minute at the sign-in page — is worth more than
/// the second a toast stays up. The reference keeps a bar above the list for
/// the same reason. It is set where the room can actually tell (a refused
/// Twitch cookie, a Bilibili socket that only sees masked names) and it goes
/// away on its own when the next connection stops looking like that, so an
/// old complaint cannot outlive the login that caused it.
final class RoomChatNoticeControllerProvider
    extends $NotifierProvider<RoomChatNoticeController, RoomChatNotice?> {
  /// The login notice the chat column wears.
  ///
  /// Not a toast: a viewer who is watching the picture when the room says "your
  /// cookie is dead" has usually missed the toast by the time they look back at
  /// the chat, and the fix — a minute at the sign-in page — is worth more than
  /// the second a toast stays up. The reference keeps a bar above the list for
  /// the same reason. It is set where the room can actually tell (a refused
  /// Twitch cookie, a Bilibili socket that only sees masked names) and it goes
  /// away on its own when the next connection stops looking like that, so an
  /// old complaint cannot outlive the login that caused it.
  RoomChatNoticeControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roomChatNoticeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$roomChatNoticeControllerHash();

  @$internal
  @override
  RoomChatNoticeController create() => RoomChatNoticeController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RoomChatNotice? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RoomChatNotice?>(value),
    );
  }
}

String _$roomChatNoticeControllerHash() =>
    r'49de1597f8be624709365bf990bfefb314b54a51';

/// The login notice the chat column wears.
///
/// Not a toast: a viewer who is watching the picture when the room says "your
/// cookie is dead" has usually missed the toast by the time they look back at
/// the chat, and the fix — a minute at the sign-in page — is worth more than
/// the second a toast stays up. The reference keeps a bar above the list for
/// the same reason. It is set where the room can actually tell (a refused
/// Twitch cookie, a Bilibili socket that only sees masked names) and it goes
/// away on its own when the next connection stops looking like that, so an
/// old complaint cannot outlive the login that caused it.

abstract class _$RoomChatNoticeController extends $Notifier<RoomChatNotice?> {
  RoomChatNotice? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<RoomChatNotice?, RoomChatNotice?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<RoomChatNotice?, RoomChatNotice?>,
              RoomChatNotice?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The talk the room's chat doors have shut out: the count the chat door
/// button and the theatre rail wear as their badge.
///
/// A mounted chat panel is an open door — the column, the theatre card, the
/// landscape drawer and the fullscreen chat all mount one — so while a panel
/// lives the viewer is looking at some chat and every arrival marks the feed
/// read. With no panel alive, arrivals past the mark left at the last close
/// are the badge. The counting follows the panel's own tab badge
/// (room_chat.dart): an identity mark, and the honest fallback when the
/// mark's row is gone.
///
/// `roomProvider` is a scoped provider, so this one declares it: the badge
/// reads the room's identity, and the same scope rules as the room's own
/// watchers apply.

@ProviderFor(RoomChatUnreadController)
final roomChatUnreadProvider = RoomChatUnreadControllerProvider._();

/// The talk the room's chat doors have shut out: the count the chat door
/// button and the theatre rail wear as their badge.
///
/// A mounted chat panel is an open door — the column, the theatre card, the
/// landscape drawer and the fullscreen chat all mount one — so while a panel
/// lives the viewer is looking at some chat and every arrival marks the feed
/// read. With no panel alive, arrivals past the mark left at the last close
/// are the badge. The counting follows the panel's own tab badge
/// (room_chat.dart): an identity mark, and the honest fallback when the
/// mark's row is gone.
///
/// `roomProvider` is a scoped provider, so this one declares it: the badge
/// reads the room's identity, and the same scope rules as the room's own
/// watchers apply.
final class RoomChatUnreadControllerProvider
    extends $NotifierProvider<RoomChatUnreadController, int> {
  /// The talk the room's chat doors have shut out: the count the chat door
  /// button and the theatre rail wear as their badge.
  ///
  /// A mounted chat panel is an open door — the column, the theatre card, the
  /// landscape drawer and the fullscreen chat all mount one — so while a panel
  /// lives the viewer is looking at some chat and every arrival marks the feed
  /// read. With no panel alive, arrivals past the mark left at the last close
  /// are the badge. The counting follows the panel's own tab badge
  /// (room_chat.dart): an identity mark, and the honest fallback when the
  /// mark's row is gone.
  ///
  /// `roomProvider` is a scoped provider, so this one declares it: the badge
  /// reads the room's identity, and the same scope rules as the room's own
  /// watchers apply.
  RoomChatUnreadControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roomChatUnreadProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[roomProvider],
        $allTransitiveDependencies: <ProviderOrFamily>{
          RoomChatUnreadControllerProvider.$allTransitiveDependencies0,
          RoomChatUnreadControllerProvider.$allTransitiveDependencies1,
          RoomChatUnreadControllerProvider.$allTransitiveDependencies2,
          RoomChatUnreadControllerProvider.$allTransitiveDependencies3,
        },
      );

  static final $allTransitiveDependencies0 = roomProvider;
  static final $allTransitiveDependencies1 =
      RoomControllerProvider.$allTransitiveDependencies0;
  static final $allTransitiveDependencies2 =
      RoomControllerProvider.$allTransitiveDependencies1;
  static final $allTransitiveDependencies3 =
      RoomControllerProvider.$allTransitiveDependencies2;

  @override
  String debugGetCreateSourceHash() => _$roomChatUnreadControllerHash();

  @$internal
  @override
  RoomChatUnreadController create() => RoomChatUnreadController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$roomChatUnreadControllerHash() =>
    r'94d80910fc0f3a91219cb3a3633783a5ff505f00';

/// The talk the room's chat doors have shut out: the count the chat door
/// button and the theatre rail wear as their badge.
///
/// A mounted chat panel is an open door — the column, the theatre card, the
/// landscape drawer and the fullscreen chat all mount one — so while a panel
/// lives the viewer is looking at some chat and every arrival marks the feed
/// read. With no panel alive, arrivals past the mark left at the last close
/// are the badge. The counting follows the panel's own tab badge
/// (room_chat.dart): an identity mark, and the honest fallback when the
/// mark's row is gone.
///
/// `roomProvider` is a scoped provider, so this one declares it: the badge
/// reads the room's identity, and the same scope rules as the room's own
/// watchers apply.

abstract class _$RoomChatUnreadController extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The last entry's timings.

@ProviderFor(RoomOpenRecordController)
final roomOpenRecordProvider = RoomOpenRecordControllerProvider._();

/// The last entry's timings.
final class RoomOpenRecordControllerProvider
    extends $NotifierProvider<RoomOpenRecordController, RoomOpenRecord?> {
  /// The last entry's timings.
  RoomOpenRecordControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roomOpenRecordProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$roomOpenRecordControllerHash();

  @$internal
  @override
  RoomOpenRecordController create() => RoomOpenRecordController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RoomOpenRecord? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RoomOpenRecord?>(value),
    );
  }
}

String _$roomOpenRecordControllerHash() =>
    r'dbec49abc800a4925635065442936e8ef2bdd2d8';

/// The last entry's timings.

abstract class _$RoomOpenRecordController extends $Notifier<RoomOpenRecord?> {
  RoomOpenRecord? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<RoomOpenRecord?, RoomOpenRecord?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<RoomOpenRecord?, RoomOpenRecord?>,
              RoomOpenRecord?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// One open live room: its detail, its play plan, the playback over
/// media_core's live controller, and the danmaku session beside it.
///
/// One room plays at a time (the route pushes one page); reopening — the
/// same room or another — resets the state, tears the old playback and
/// danmaku session down, and starts over. The room's identity is not the
/// provider's identity: it is just the room being watched.

@ProviderFor(RoomController)
final roomProvider = RoomControllerProvider._();

/// One open live room: its detail, its play plan, the playback over
/// media_core's live controller, and the danmaku session beside it.
///
/// One room plays at a time (the route pushes one page); reopening — the
/// same room or another — resets the state, tears the old playback and
/// danmaku session down, and starts over. The room's identity is not the
/// provider's identity: it is just the room being watched.
final class RoomControllerProvider
    extends $NotifierProvider<RoomController, RoomState> {
  /// One open live room: its detail, its play plan, the playback over
  /// media_core's live controller, and the danmaku session beside it.
  ///
  /// One room plays at a time (the route pushes one page); reopening — the
  /// same room or another — resets the state, tears the old playback and
  /// danmaku session down, and starts over. The room's identity is not the
  /// provider's identity: it is just the room being watched.
  RoomControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roomProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[roomPlaybackStandbyProvider],
        $allTransitiveDependencies: <ProviderOrFamily>[
          RoomControllerProvider.$allTransitiveDependencies0,
          RoomControllerProvider.$allTransitiveDependencies1,
          RoomControllerProvider.$allTransitiveDependencies2,
        ],
      );

  static final $allTransitiveDependencies0 = roomPlaybackStandbyProvider;
  static final $allTransitiveDependencies1 =
      RoomPlaybackStandbyProvider.$allTransitiveDependencies0;
  static final $allTransitiveDependencies2 =
      RoomPlaybackStandbyProvider.$allTransitiveDependencies1;

  @override
  String debugGetCreateSourceHash() => _$roomControllerHash();

  @$internal
  @override
  RoomController create() => RoomController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RoomState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RoomState>(value),
    );
  }
}

String _$roomControllerHash() => r'2516d10edd6df9f107e2be012a483d4dca17af72';

/// One open live room: its detail, its play plan, the playback over
/// media_core's live controller, and the danmaku session beside it.
///
/// One room plays at a time (the route pushes one page); reopening — the
/// same room or another — resets the state, tears the old playback and
/// danmaku session down, and starts over. The room's identity is not the
/// provider's identity: it is just the room being watched.

abstract class _$RoomController extends $Notifier<RoomState> {
  RoomState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<RoomState, RoomState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<RoomState, RoomState>,
              RoomState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The open room's flying danmaku engine (the flame widget's controller);
/// null until the room's danmaku pipeline exists.

@ProviderFor(barrage)
final barrageProvider = BarrageProvider._();

/// The open room's flying danmaku engine (the flame widget's controller);
/// null until the room's danmaku pipeline exists.

final class BarrageProvider
    extends
        $FunctionalProvider<
          BarrageController?,
          BarrageController?,
          BarrageController?
        >
    with $Provider<BarrageController?> {
  /// The open room's flying danmaku engine (the flame widget's controller);
  /// null until the room's danmaku pipeline exists.
  BarrageProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'barrageProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[roomProvider],
        $allTransitiveDependencies: <ProviderOrFamily>{
          BarrageProvider.$allTransitiveDependencies0,
          BarrageProvider.$allTransitiveDependencies1,
          BarrageProvider.$allTransitiveDependencies2,
          BarrageProvider.$allTransitiveDependencies3,
        },
      );

  static final $allTransitiveDependencies0 = roomProvider;
  static final $allTransitiveDependencies1 =
      RoomControllerProvider.$allTransitiveDependencies0;
  static final $allTransitiveDependencies2 =
      RoomControllerProvider.$allTransitiveDependencies1;
  static final $allTransitiveDependencies3 =
      RoomControllerProvider.$allTransitiveDependencies2;

  @override
  String debugGetCreateSourceHash() => _$barrageHash();

  @$internal
  @override
  $ProviderElement<BarrageController?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BarrageController? create(Ref ref) {
    return barrage(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BarrageController? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BarrageController?>(value),
    );
  }
}

String _$barrageHash() => r'd51cc00e7814b64ada74443d8a22b8b9bb39fb76';
