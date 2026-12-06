import 'package:pure_live/l10n/translations.dart';

/// Audience figures in compact units: ten-thousands and hundred-millions
/// on a Chinese locale — the Chinese web's own 万/亿 — and the K/M ladder
/// the same tiers read as elsewhere; bare under ten thousand, and nothing
/// for an unknown count.
extension AudienceFormat on int {
  /// The display text of this figure; an empty string when null.
  static String format(int? value) {
    final figure = value;
    if (figure == null || figure < 0) return '';
    if (figure >= 100000000) {
      final yi = figure / 100000000;
      return '${_trim(yi)}${t.common.audienceYi}';
    }
    if (figure >= 10000) {
      final wan = figure / 10000;
      return '${_trim(wan)}${t.common.audienceWan}';
    }
    return '$figure';
  }

  static String _trim(double value) =>
      value == value.roundToDouble() ? value.toInt().toString() : value.toStringAsFixed(1);
}
