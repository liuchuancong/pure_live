import 'dart:convert';

import 'package:flutter/foundation.dart' show immutable;
import 'package:live_storage/live_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'hongguo_card_settings.g.dart';

/// One piece a series card can draw. The card's design is fixed; a choice
/// only decides whether the piece appears.
enum HongguoCardElement {
  /// The board position flag in the cover's top-left corner.
  rank,

  /// The source's own corner tag (爆剧 / 新剧 / 独播) beside the rank pill.
  coverTags,

  /// The 今日 marker at the cover's bottom-start (only when `today` is sent).
  today,

  /// The score at the end of info line 3 (and only when a listing sends it).
  score,

  /// The episode count at the end of info line 2.
  episodes,

  /// The red heart naming a title this device keeps, bare at the cover's end.
  favorite,

  /// The heat line in info line 3.
  hot,

  /// The category line in info line 2.
  category,

  /// The whole info lines 2 and 3 under the title. When off, lines 2 and 3
  /// fold away together and their child switches disable.
  meta,
}

/// Which pieces a series card draws.
@immutable
final class HongguoCardVisibility {
  /// Creates a visibility set.
  const HongguoCardVisibility(this.hidden, {this.hoverPreview = true});

  /// Hides exactly [hidden].
  factory HongguoCardVisibility.hiding(Iterable<HongguoCardElement> hidden, {bool hoverPreview = true}) =>
      HongguoCardVisibility(Set.unmodifiable(hidden), hoverPreview: hoverPreview);

  /// Reads stored visibility; anything unreadable falls back to the default.
  ///
  /// An element's name is its stored identity and none has ever changed, so a
  /// set written before a piece existed leaves that piece to the designed
  /// default rather than losing the choices it did record: an absent name means
  /// drawn and an unknown one is skipped.
  factory HongguoCardVisibility.fromJson(Object? value) {
    if (value is! Map) return standard;
    final hidden = value['hidden'];
    if (hidden is! List) return standard;
    final elements = <HongguoCardElement>{};
    for (final name in hidden) {
      if (name is! String) continue;
      for (final element in HongguoCardElement.values) {
        if (element.name == name) {
          elements.add(element);
          break;
        }
      }
    }
    final hoverPreview = value['hoverPreview'] != false;
    return HongguoCardVisibility.hiding(elements, hoverPreview: hoverPreview);
  }

  /// The designed default. The episode count and the score start off; hover
  /// preview keeps its historical on default.
  static const HongguoCardVisibility standard = HongguoCardVisibility({
    HongguoCardElement.episodes,
    HongguoCardElement.score,
  });

  /// The pieces not drawn.
  final Set<HongguoCardElement> hidden;

  /// Whether a resting mouse pointer on a poster card starts a muted trial
  /// preview of the drama on desktop (the 10th switch, alongside the 9 pieces).
  final bool hoverPreview;

  /// Whether [element] is drawn.
  bool shows(HongguoCardElement element) => !hidden.contains(element);

  /// A copy with [element] on or off.
  HongguoCardVisibility withElement(HongguoCardElement element, {required bool visible}) {
    final next = {...hidden};
    visible ? next.remove(element) : next.add(element);
    return HongguoCardVisibility.hiding(next, hoverPreview: hoverPreview);
  }

  /// A copy with desktop hover preview on or off.
  HongguoCardVisibility withHoverPreview({required bool value}) => HongguoCardVisibility(hidden, hoverPreview: value);

  /// The stored form.
  Map<String, Object?> toJson() => {
    'hidden': [
      for (final element in HongguoCardElement.values)
        if (hidden.contains(element)) element.name,
    ],
    'hoverPreview': hoverPreview,
  };

  @override
  bool operator ==(Object other) =>
      other is HongguoCardVisibility &&
      other.hoverPreview == hoverPreview &&
      other.hidden.length == hidden.length &&
      other.hidden.containsAll(hidden);

  @override
  int get hashCode => Object.hash(hoverPreview, Object.hashAllUnordered(hidden));
}

/// The key the card visibility lives under; one set for every device.
const String kHongguoCardPrefsKey = 'interface.hongguoCard';

/// Owns the series card's visibility under `interface.hongguoCard`.
///
/// Base, not final: a test substitutes the store write for an in-memory one,
/// since a write never lands under the widget test's clock.
@Riverpod(keepAlive: true, name: 'hongguoCardSettingsProvider')

base class HongguoCardSettingsController extends _$HongguoCardSettingsController {
  @override
  HongguoCardVisibility build() {
    final String? raw;
    try {
      raw = StoragePrefs.getString(kHongguoCardPrefsKey);
    } on Object {
      return HongguoCardVisibility.standard;
    }
    if (raw == null || raw.trim().isEmpty) return HongguoCardVisibility.standard;
    try {
      return HongguoCardVisibility.fromJson(jsonDecode(raw));
    } on Object {
      return HongguoCardVisibility.standard;
    }
  }

  /// Replaces the visibility and writes it through.
  Future<void> set(HongguoCardVisibility visibility) async {
    state = visibility;
    try {
      await StoragePrefs.setString(kHongguoCardPrefsKey, jsonEncode(visibility.toJson()));
    } on Object {
      // A preference; a closed store loses it.
    }
  }

  /// Puts one piece on or off.
  Future<void> setElement(HongguoCardElement element, {required bool visible}) =>
      set(state.withElement(element, visible: visible));

  /// Puts desktop hover preview on or off.
  Future<void> setHoverPreview({required bool value}) => set(state.withHoverPreview(value: value));

  /// Puts the card back to the designed default.
  Future<void> reset() => set(HongguoCardVisibility.standard);
}
