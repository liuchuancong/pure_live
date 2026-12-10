// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_shield_count.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// How many of the room's messages the viewer's own shield hid: a blocked
/// name, a blocked word (its pattern included), 「屏蔽只有表情的弹幕」 and
/// 「屏蔽超长弹幕」 — the room's 「本场已屏蔽 N 条」.
///
/// Counted, never stored: a new room starts at zero, because the number answers
/// a question about this visit and not about the rule set.
///
/// A message the pipeline dropped as a duplicate, a collapsed repeat or a close
/// match is not in it. Those are the room's own traffic; the four rules above
/// are things the viewer asked never to see, and mixing the two would make the
/// line measure how busy the room was rather than whether the shield works.

@ProviderFor(RoomShieldCountController)
final roomShieldCountProvider = RoomShieldCountControllerProvider._();

/// How many of the room's messages the viewer's own shield hid: a blocked
/// name, a blocked word (its pattern included), 「屏蔽只有表情的弹幕」 and
/// 「屏蔽超长弹幕」 — the room's 「本场已屏蔽 N 条」.
///
/// Counted, never stored: a new room starts at zero, because the number answers
/// a question about this visit and not about the rule set.
///
/// A message the pipeline dropped as a duplicate, a collapsed repeat or a close
/// match is not in it. Those are the room's own traffic; the four rules above
/// are things the viewer asked never to see, and mixing the two would make the
/// line measure how busy the room was rather than whether the shield works.
final class RoomShieldCountControllerProvider
    extends $NotifierProvider<RoomShieldCountController, int> {
  /// How many of the room's messages the viewer's own shield hid: a blocked
  /// name, a blocked word (its pattern included), 「屏蔽只有表情的弹幕」 and
  /// 「屏蔽超长弹幕」 — the room's 「本场已屏蔽 N 条」.
  ///
  /// Counted, never stored: a new room starts at zero, because the number answers
  /// a question about this visit and not about the rule set.
  ///
  /// A message the pipeline dropped as a duplicate, a collapsed repeat or a close
  /// match is not in it. Those are the room's own traffic; the four rules above
  /// are things the viewer asked never to see, and mixing the two would make the
  /// line measure how busy the room was rather than whether the shield works.
  RoomShieldCountControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roomShieldCountProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$roomShieldCountControllerHash();

  @$internal
  @override
  RoomShieldCountController create() => RoomShieldCountController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$roomShieldCountControllerHash() =>
    r'70c0a420a4fe2289d20450b9219af19e2d5cbe2d';

/// How many of the room's messages the viewer's own shield hid: a blocked
/// name, a blocked word (its pattern included), 「屏蔽只有表情的弹幕」 and
/// 「屏蔽超长弹幕」 — the room's 「本场已屏蔽 N 条」.
///
/// Counted, never stored: a new room starts at zero, because the number answers
/// a question about this visit and not about the rule set.
///
/// A message the pipeline dropped as a duplicate, a collapsed repeat or a close
/// match is not in it. Those are the room's own traffic; the four rules above
/// are things the viewer asked never to see, and mixing the two would make the
/// line measure how busy the room was rather than whether the shield works.

abstract class _$RoomShieldCountController extends $Notifier<int> {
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
