/// A full-screen picture viewer for a post's own pictures — a comment's
/// images, a dynamic's photos: black around, the picture pinch-zoomable,
/// a swipe walking to the next one, a tap or the system back closing it.
/// Light by design — it shows the pictures a list already carries and asks
/// for nothing else.
library;

import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show HapticFeedback, LogicalKeyboardKey;
import 'package:flutter/widgets.dart';

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/room/page/shortcuts/room_shortcuts.dart' show NotWhileEditingActivator;
import 'package:pure_live/shared/images/app_image_cache.dart' show cachedImage;
import 'package:pure_live/shared/motion/pl_motion.dart' show PlMotion;
import 'package:pure_live/shared/share/app_share.dart' show copyText;

/// Opens [urls] full-screen, starting at [initial] on a DS modal page route
/// (motion tokens inside, full-screen black stage) with the keyboard focus
/// moved into the viewer while it lives.
Future<void> showVodImageViewer(BuildContext context, {required List<String> urls, int initial = 0}) {
  final pictures = [
    for (final url in urls)
      if (url.trim().isNotEmpty) url.trim(),
  ];
  if (pictures.isEmpty) return Future<void>.value();
  final first = initial.clamp(0, pictures.length - 1);
  return Navigator.of(
    context,
    rootNavigator: true,
  ).push(DsPageRoute<void>(fullscreenDialog: true, builder: (_) => _Viewer(pictures: pictures, initial: first)));
}

final class _Viewer extends StatefulWidget {
  const _Viewer({required this.pictures, required this.initial});

  final List<String> pictures;
  final int initial;

  @override
  State<_Viewer> createState() => _ViewerState();
}

final class _ViewerState extends State<_Viewer> {
  late final PageController _pages = PageController(initialPage: widget.initial);
  late final FocusNode _keys = FocusNode(debugLabel: 'VodImageViewer');
  FocusNode? _returnFocus;
  late int _index = widget.initial;
  bool _chrome = true;

  @override
  void initState() {
    super.initState();
    _returnFocus = FocusManager.instance.primaryFocus;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _keys.requestFocus();
    });
  }

  @override
  void dispose() {
    final back = _returnFocus;
    _keys.dispose();
    _pages.dispose();
    if (back != null && back.canRequestFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (back.canRequestFocus) back.requestFocus();
      });
    }
    super.dispose();
  }

  void _onPage(int index) {
    if (index == _index) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _index = index);
  }

  void _goTo(int index) {
    final target = index.clamp(0, widget.pictures.length - 1);
    if (target == _index) return;
    final motion = PlMotion.of(context);
    _pages.animateToPage(target, duration: motion.quick, curve: motion.toneCurve);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final pictures = widget.pictures;
    final url = pictures[_index];
    final bindings = <ShortcutActivator, VoidCallback>{
      const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.arrowLeft)): () =>
          _goTo(_index - 1),
      const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.arrowRight)): () =>
          _goTo(_index + 1),
      const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.pageUp)): () => _goTo(_index - 1),
      const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.pageDown)): () => _goTo(_index + 1),
    };
    return Focus(
      focusNode: _keys,
      child: CallbackShortcuts(
        bindings: bindings,
        child: ColoredBox(
          color: const Color(0xFF000000),
          child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _pages,
            itemCount: pictures.length,
            onPageChanged: _onPage,
            itemBuilder: (context, index) {
              final address = pictures[index];
              return GestureDetector(
                onTap: () => setState(() => _chrome = !_chrome),
                // The zoom is the viewer's own; a tap on the picture only
                // folds the chrome, and the system back always leaves.
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 5,
                  child: Image(
                    image: cachedImage(address, width: 1600),
                    fit: BoxFit.contain,
                    semanticLabel: t.vod.pictureNumber(index: index + 1, total: pictures.length),
                    errorBuilder: (context, error, stack) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(DsSpace.s24),
                        child: Text(
                          t.vod.pictureFailed,
                          textAlign: TextAlign.center,
                          style: theme.typography.body.copyWith(color: const Color(0xFFBBBBBB)),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          if (_chrome) ...[
            // A gradient under the top chrome keeps the words readable
            // over a bright picture.
            const PositionedDirectional(
              top: 0,
              start: 0,
              end: 0,
              height: 96,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x99000000), Color(0x00000000)],
                    ),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              top: DsSpace.s8,
              start: DsSpace.s8,
              end: DsSpace.s8,
              child: SafeArea(
                bottom: false,
                child: Row(
                  children: [
                    DsButton.icon(
                      variant: DsButtonVariant.ghost,
                      icon: const DsIcon(DsIcons.x, size: 20, color: Color(0xFFEEEEEE)),
                      semanticLabel: t.common.close,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const Spacer(),
                    // The stage's own ink, however the page is themed.
                    Text(
                      t.vod.pictureNumber(index: _index + 1, total: pictures.length),
                      style: theme.typography.numeric(
                        theme.typography.labelStrong.copyWith(
                          color: const Color(0xFFEEEEEE),
                          shadows: kVodViewerShadows,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (pictures.length > 1)
                      DsButton.icon(
                        variant: DsButtonVariant.ghost,
                        icon: const DsIcon(DsIcons.chevronLeft, size: 20, color: Color(0xFFEEEEEE)),
                        semanticLabel: t.vod.pictureNumber(index: _index > 0 ? _index : pictures.length, total: pictures.length),
                        onPressed: _index > 0 ? () => _goTo(_index - 1) : null,
                      ),
                    if (pictures.length > 1)
                      DsButton.icon(
                        variant: DsButtonVariant.ghost,
                        icon: const DsIcon(DsIcons.chevronRight, size: 20, color: Color(0xFFEEEEEE)),
                        semanticLabel: t.vod.pictureNumber(
                          index: _index + 2 <= pictures.length ? _index + 2 : 1,
                          total: pictures.length,
                        ),
                        onPressed: _index + 1 < pictures.length ? () => _goTo(_index + 1) : null,
                      ),
                    DsTooltip(
                      message: t.vod.copyPictureLink,
                      child: DsButton.icon(
                        variant: DsButtonVariant.ghost,
                        icon: const DsIcon(DsIcons.link2, size: 20, color: Color(0xFFEEEEEE)),
                        semanticLabel: t.vod.copyPictureLink,
                        onPressed: () => unawaited(copyText(context, url)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          ],
          ),
        ),
      ),
    );
  }
}

/// The shadows that keep the viewer's words readable over any picture.
const List<Shadow> kVodViewerShadows = [Shadow(blurRadius: 8, color: Color(0xCC000000))];
