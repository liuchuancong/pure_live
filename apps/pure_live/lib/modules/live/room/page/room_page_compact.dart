part of 'room_page.dart';

typedef RoomLandscapeBudget = ({
  double topContent,
  double messagesHeight,
  double composerMax,
  double pictureFloor,
  bool showInfo,
  bool showComposer,
});

RoomLandscapeBudget referenceRoomLandscapeBudget({
  required double height,
  required double safeTop,
  required double safeBottom,
  required bool hasComposer,
  required double composerHeight,
}) {
  final usable = math.max(0, height - safeTop - safeBottom).toDouble();
  final preferredTop = math.min(56, math.max(40, usable * .14));
  final preferredMessages = math.min(260, math.max(104, usable * .34));
  final pictureFloor = hasComposer ? math.min(84, math.max(0, usable - _kStackedComposerFloor)).toDouble() : 120.0;
  final fixedBudget = math.max(0, usable - pictureFloor).toDouble();
  final showInfo = usable >= pictureFloor + (hasComposer ? _kStackedComposerFloor : 0) + 40;
  final topContent = showInfo
      ? math.min(preferredTop, math.max(0, fixedBudget - (hasComposer ? _kStackedComposerFloor : 0))).toDouble()
      : 0.0;
  final messagesHeight = math.min(preferredMessages, math.max(0, fixedBudget - topContent)).toDouble();
  final showComposer = hasComposer && messagesHeight >= _kStackedComposerFloor;
  return (
    topContent: topContent,
    messagesHeight: messagesHeight,
    composerMax: math.min(composerHeight, messagesHeight),
    pictureFloor: pictureFloor,
    showInfo: showInfo,
    showComposer: showComposer,
  );
}
