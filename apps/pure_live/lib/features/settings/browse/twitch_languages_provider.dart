import 'dart:async' show StreamSubscription, Timer, unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_storage/live_storage.dart' show StoragePrefs;

/// The broadcaster-language codes the Twitch directory can be filtered to
/// (the reference's `TwitchLanguagesTile.languages`).
const List<String> kTwitchLanguageCodes = [
  'zh',
  'en',
  'ko',
  'ja',
  'es',
  'pt',
  'de',
  'fr',
  'ru',
  'it',
  'th',
  'vi',
  'id',
  'tr',
  'pl',
];

/// The reference's legacy preset: Chinese and Korean only.
const List<String> kTwitchLegacyLanguages = ['zh', 'ko'];

/// The stored key.
const String kTwitchLanguagesKey = 'sites.twitch.languages';

/// Owns the Twitch directory filter; an empty list means every language.
final class TwitchLanguagesController extends Notifier<List<String>> {
  StreamSubscription<Set<String>>? _subscription;
  Timer? _reload;

  @override
  List<String> build() {
    // A second window (or a backup restore) writing the list directly must
    // refresh this snapshot instead of being overwritten by it on the next
    // toggle — the whole-list overwrite would otherwise erase the other
    // window's picks without a trace (the sites display watch keeps the
    // same line).
    _subscription = StoragePrefs.watch().listen(
      (keys) {
        if (!keys.contains(kTwitchLanguagesKey)) return;
        _reload?.cancel();
        _reload = Timer(const Duration(milliseconds: 800), () {
          if (ref.mounted) state = _read();
        });
      },
      onError: (Object _) {
        // A watch stream that dies leaves the list on its last read; the
        // next write goes through either way.
      },
    );
    ref.onDispose(() {
      unawaited(_subscription?.cancel() ?? Future<void>.value());
      _reload?.cancel();
    });
    return _read();
  }

  List<String> _read() {
    try {
      final stored = StoragePrefs.getStringList(kTwitchLanguagesKey) ?? const [];
      return [
        for (final code in stored)
          if (kTwitchLanguageCodes.contains(code)) code,
      ];
    } on Object {
      return const [];
    }
  }

  /// Replaces the filter and writes through; unknown codes are dropped.
  Future<void> set(List<String> codes) async {
    final next = [
      for (final code in kTwitchLanguageCodes)
        if (codes.contains(code)) code,
    ];
    state = next;
    try {
      await StoragePrefs.setStringList(kTwitchLanguagesKey, next);
    } on Object {
      // A preference; a closed store loses it.
    }
  }
}

/// The Twitch directory language filter.
final twitchLanguagesProvider = NotifierProvider<TwitchLanguagesController, List<String>>(
  TwitchLanguagesController.new,
);
