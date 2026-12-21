import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

import 'package:pure_live/features/settings/browse/languages/twitch_languages_provider.dart'
    show kTwitchLanguageCodes, kTwitchLegacyLanguages;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/widgets/app_panel.dart';

/// The localized name of a Twitch broadcaster-language code.
String twitchLanguageLabel(Translations t, String code) => switch (code) {
  'zh' => t.settings.twitchLanguage_zh,
  'en' => t.settings.twitchLanguage_en,
  'ko' => t.settings.twitchLanguage_ko,
  'ja' => t.settings.twitchLanguage_ja,
  'es' => t.settings.twitchLanguage_es,
  'pt' => t.settings.twitchLanguage_pt,
  'de' => t.settings.twitchLanguage_de,
  'fr' => t.settings.twitchLanguage_fr,
  'ru' => t.settings.twitchLanguage_ru,
  'it' => t.settings.twitchLanguage_it,
  'th' => t.settings.twitchLanguage_th,
  'vi' => t.settings.twitchLanguage_vi,
  'id' => t.settings.twitchLanguage_id,
  'tr' => t.settings.twitchLanguage_tr,
  'pl' => t.settings.twitchLanguage_pl,
  _ => code,
};

/// A one-line summary of the current filter for the row. The joiner follows
/// the locale — the audience pane's own summary uses the same branch.
String twitchLanguagesSummary(Translations t, List<String> codes) => codes.isEmpty
    ? t.settings.twitchAllLanguages
    : [for (final code in codes) twitchLanguageLabel(t, code)]
          .join(LocaleSettings.currentLocale.languageCode == 'zh' ? '、' : ', ');

/// Opens the language picker — the kit's panel, a side sheet on a wide window
/// and a bottom sheet on a narrow one, since fifteen buttons and two
/// shortcuts are a list to work through. Answers the chosen codes, or null
/// when the viewer cancelled.
Future<List<String>?> showTwitchLanguagesPanel(BuildContext context, {required List<String> initial}) =>
    showAppPanel<List<String>>(
      context: context,
      builder: (context) => _TwitchLanguagesPanel(initial: initial),
    );

final class _TwitchLanguagesPanel extends StatefulWidget {
  const _TwitchLanguagesPanel({required this.initial});

  final List<String> initial;

  @override
  State<_TwitchLanguagesPanel> createState() => _TwitchLanguagesPanelState();
}

final class _TwitchLanguagesPanelState extends State<_TwitchLanguagesPanel> {
  late final Set<String> _selected = {...widget.initial};

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return AppPanel(
      title: Text(t.settings.twitchLanguages),
      footer: Row(
        spacing: DsSpace.s8,
        children: [
          Expanded(
            child: DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(t.common.cancel),
            ),
          ),
          Expanded(
            child: DsButton(
              onPressed: () => Navigator.of(context).pop([
                for (final code in kTwitchLanguageCodes)
                  if (_selected.contains(code)) code,
              ]),
              child: Text(t.common.save),
            ),
          ),
        ],
      ),
      // The hint and fifteen language buttons travel as one list the panel
      // scrolls, the actions kept along its foot.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DsSpace.s12,
        children: [
          Text(t.settings.twitchLanguagesHint, style: theme.typography.small.copyWith(color: colors.textMuted)),
          // The two shortcuts are states too, and wear the same choice chip
          // as the languages below: all languages is the empty set, the
          // legacy pair the set it fills. A filled button read as an action
          // and left the current filter unmarked.
          Wrap(
            spacing: DsSpace.s8,
            runSpacing: DsSpace.s8,
            children: [
              DsChip(
                label: Text(t.settings.twitchAllLanguages),
                selected: _selected.isEmpty,
                onChanged: (_) => setState(_selected.clear),
              ),
              DsChip(
                label: Text(t.settings.twitchLegacyLanguages),
                selected:
                    _selected.length == kTwitchLegacyLanguages.length &&
                    kTwitchLegacyLanguages.every(_selected.contains),
                onChanged: (_) => setState(
                  () => _selected
                    ..clear()
                    ..addAll(kTwitchLegacyLanguages),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: DsSpace.s8,
            runSpacing: DsSpace.s8,
            children: [
              for (final code in kTwitchLanguageCodes)
                DsChip(
                  label: Text(twitchLanguageLabel(t, code)),
                  selected: _selected.contains(code),
                  onChanged: (on) => setState(() {
                    if (on) {
                      _selected.add(code);
                    } else {
                      _selected.remove(code);
                    }
                  }),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
