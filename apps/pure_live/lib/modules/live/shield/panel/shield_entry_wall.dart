import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart' show DanmakuBlockPattern;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/shield/panel/shield_add_field.dart';
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// How many entries the wall draws before the count line takes over.
const int kShieldEntryListPreview = 100;

/// Entry count at which the inline filter field appears so large lists remain
/// quick to search without cluttering short ones.
const int _kSearchThreshold = 12;

/// One managed list's body — the full-width add field, a quiet toolbar with
/// count & clear action, an optional local filter for larger lists, and a wrap
/// of lightweight removable chips (with distinct regex styling for `/…/`
/// patterns). Shared by both the settings pane and the live room panel.
final class ShieldEntryWall extends ConsumerStatefulWidget {
  /// The list's body.
  const ShieldEntryWall({
    required this.entries,
    required this.fieldHint,
    required this.onAdd,
    required this.onRemove,
    required this.onClear,
    this.hasRoom,
    this.acceptsPatterns = false,
    this.leadingIcon,
    this.emptyIcon,
    this.emptyText,
    this.countLabel,
    this.compact = false,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  /// The entries, in stored order.
  final List<String> entries;

  /// The add field's placeholder.
  final String fieldHint;

  /// Whether a word written `/…/` means a regular expression here.
  final bool acceptsPatterns;

  /// Leading icon inside the add field.
  final DsIconData? leadingIcon;

  /// Icon shown in the empty-state box when [entries] is empty.
  final DsIconData? emptyIcon;

  /// Empty-state message shown when [entries] is empty.
  final String? emptyText;

  /// Optional count label shown in the toolbar (defaults to `entriesCount`).
  final String? countLabel;

  /// Whether the wall sits in a narrow column (tighter spacing and padding).
  final bool compact;

  /// Outer padding around the wall.
  final EdgeInsetsGeometry padding;

  /// Adds an entry; answers false when it is empty or a duplicate.
  final Future<bool> Function(String value) onAdd;

  /// Whether the list still takes an entry, read at the moment of the press;
  /// the field says "full" instead of "already here" when it answers false.
  final Future<bool> Function()? hasRoom;

  /// Removes one entry.
  final Future<void> Function(String value) onRemove;

  /// Drops every entry.
  final Future<void> Function() onClear;

  @override
  ConsumerState<ShieldEntryWall> createState() => _ShieldEntryWallState();
}

final class _ShieldEntryWallState extends ConsumerState<ShieldEntryWall> {
  final TextEditingController _search = TextEditingController();

  /// Whether the viewer asked for the whole wall instead of its head.
  bool _expanded = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final entries = widget.entries;
    final showSearch = entries.length >= _kSearchThreshold;
    final query = showSearch ? _search.text.trim().toLowerCase() : '';
    final filtered = query.isEmpty
        ? entries
        : [
            for (final entry in entries)
              if (entry.toLowerCase().contains(query)) entry,
          ];
    final visible = _expanded ? filtered.length : kShieldEntryListPreview;
    final countText = widget.countLabel ?? t.shield.entriesCount(count: entries.length);

    return Padding(
      padding: widget.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: widget.compact ? DsSpace.s8 : DsSpace.s12,
        children: [
          ShieldAddField(
            fieldHint: widget.fieldHint,
            acceptsPatterns: widget.acceptsPatterns,
            leadingIcon: widget.leadingIcon,
            onAdd: widget.onAdd,
            hasRoom: widget.hasRoom,
          ),
          if (entries.isEmpty)
            if (widget.emptyText case final emptyText?)
              _ShieldEmptyBox(
                icon: widget.emptyIcon ?? widget.leadingIcon ?? DsIcons.shield,
                text: emptyText,
                hint: widget.acceptsPatterns ? t.shield.regexHint : null,
                compact: widget.compact,
              )
            else
              const SizedBox.shrink()
          else ...[
            Row(
              spacing: DsSpace.s8,
              children: [
                Text(
                  query.isEmpty ? countText : '${filtered.length} / ${entries.length}',
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
                const Spacer(),
                DsButton(
                  variant: DsButtonVariant.dangerSoft,
                  size: DsSize.xs,
                  onPressed: () => unawaited(_clear(context)),
                  child: Text(t.shield.clear),
                ),
              ],
            ),
            if (showSearch)
              DsTextField(
                controller: _search,
                clearable: true,
                leading: DsIcon(DsIcons.search, size: 14, color: colors.textSubtle),
                placeholder: t.shield.searchHint,
                semanticLabel: t.shield.searchHint,
                style: DsTextFieldStyle(height: theme.sizes.xs),
                onChanged: (_) => setState(() {}),
              ),
            if (filtered.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: DsSpace.s16),
                child: Text(
                  t.shield.searchEmpty,
                  textAlign: TextAlign.center,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
              )
            else
              Wrap(
                spacing: DsSpace.s6,
                runSpacing: DsSpace.s6,
                children: [
                  for (final entry in filtered.take(visible))
                    _ShieldEntryChip(
                      label: entry,
                      isPattern: widget.acceptsPatterns && DanmakuBlockPattern.isPattern(entry),
                      semanticLabel: '${t.shield.removeEntry} $entry',
                      onRemove: () => unawaited(_remove(context, entry)),
                    ),
                  if (filtered.length > visible)
                    DsButton(
                      variant: DsButtonVariant.ghost,
                      size: DsSize.xs,
                      onPressed: () => setState(() => _expanded = true),
                      child: Text(t.shield.moreNotShown(count: filtered.length - visible)),
                    )
                  else if (_expanded && filtered.length > kShieldEntryListPreview)
                    DsButton(
                      variant: DsButtonVariant.ghost,
                      size: DsSize.xs,
                      onPressed: () => setState(() => _expanded = false),
                      child: Text(t.shield.collapseMore),
                    ),
                ],
              ),
          ],
        ],
      ),
    );
  }

  Future<void> _remove(BuildContext context, String value) async {
    await widget.onRemove(value);
    if (!context.mounted) return;
    showDsToast(context: context, title: context.t.shield.removed);
  }

  Future<void> _clear(BuildContext context) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.shield.clear,
      description: t.shield.clearConfirmDesc,
      confirmLabel: t.common.confirm,
      destructive: true,
    );
    if (!confirmed) return;
    _search.clear();
    await widget.onClear();
    if (!context.mounted) return;
    showDsToast(context: context, title: t.shield.cleared);
  }
}

/// Lightweight removable pill for one blocked keyword or user. Regex patterns
/// (`/…/`) carry an accent tint, monospace font and regex glyph so they read
/// apart from plain text matches at a glance.
final class _ShieldEntryChip extends StatelessWidget {
  const _ShieldEntryChip({
    required this.label,
    required this.isPattern,
    required this.semanticLabel,
    required this.onRemove,
  });

  final String label;
  final bool isPattern;
  final String semanticLabel;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final dangerInk = colors.status(DsStatus.danger).text;
    final patternBorder = colors.accent.withValues(alpha: theme.isDark ? 0.42 : 0.30);
    return DsPressable(
      semanticLabel: semanticLabel,
      onPressed: onRemove,
      builder: (context, states, _) {
        final hovered = states.contains(WidgetState.hovered);
        final pressed = states.contains(WidgetState.pressed);
        final focused = states.contains(WidgetState.focused);
        final background = pressed
            ? colors.controlPress
            : hovered
            ? colors.controlHover
            : isPattern
            ? (theme.isDark ? colors.control : colors.accentTint)
            : colors.control;
        final borderColor = isPattern
            ? patternBorder
            : hovered
            ? colors.borderControl
            : colors.border;
        return Container(
          constraints: const BoxConstraints(minHeight: 28),
          padding: EdgeInsetsDirectional.fromSTEB(
            isPattern ? DsSpace.s8 : DsSpace.s12,
            DsSpace.s4,
            DsSpace.s6,
            DsSpace.s4,
          ),
          decoration: DsBoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(DsRadii.pill),
            shadows: [DsShadow.innerRing(borderColor), if (focused) ...theme.focusShadows],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s4,
            children: [
              if (isPattern) DsIcon(DsIcons.regex, size: 12, color: colors.accentText),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.small.copyWith(
                    color: isPattern ? colors.accentText : colors.text,
                    fontFamily: isPattern ? theme.typography.monoFamily : null,
                  ),
                ),
              ),
              DsIcon(DsIcons.close, size: 12, color: hovered ? dangerInk : colors.textSubtle),
            ],
          ),
        );
      },
    );
  }
}

/// Centered empty placeholder replacing the old clickable-looking list row.
final class _ShieldEmptyBox extends StatelessWidget {
  const _ShieldEmptyBox({required this.icon, required this.text, required this.compact, this.hint});

  final DsIconData icon;
  final String text;
  final String? hint;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: DsSpace.s16, vertical: compact ? DsSpace.s20 : DsSpace.s24),
      decoration: BoxDecoration(
        color: colors.control.withValues(alpha: theme.isDark ? 0.45 : 0.65),
        borderRadius: BorderRadius.circular(theme.radii.card),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: DsSpace.s6,
        children: [
          DsIcon(icon, size: compact ? 18 : 20, color: colors.textSubtle),
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.typography.small.copyWith(color: colors.textMuted),
          ),
          if (hint case final hint?)
            Text(
              hint,
              textAlign: TextAlign.center,
              style: theme.typography.caption.copyWith(color: colors.textSubtle),
            ),
        ],
      ),
    );
  }
}
