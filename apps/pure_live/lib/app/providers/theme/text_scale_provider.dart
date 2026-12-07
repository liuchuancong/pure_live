import 'dart:async' show Timer, unawaited;
import 'dart:math' as math;

import 'package:flutter/widgets.dart' show TextScaler;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_storage/live_storage.dart' show StoragePrefs;

/// The app's typography scale: 80 %–150 % over the platform's own size.
const double kDefaultTextScaleFactor = 1;
const double kMinTextScaleFactor = 0.8;
const double kMaxTextScaleFactor = 1.5;

/// One slider notch: 5 %.
const double kTextScaleStep = 0.05;

/// The most the platform's text size and the app's factor may grow together.
const double kAppTextScaleLimit = 2;

/// The platform's text size times [factor], capped at [kAppTextScaleLimit].
///
/// The reference multiplies rather than replaces the system scale, so a
/// viewer who raised the OS text size keeps that size when the app factor
/// stays at 100 %.
final class AppTextScaler extends TextScaler {
  const AppTextScaler(this.system, this.factor);

  final TextScaler system;
  final double factor;

  @override
  double scale(double fontSize) => math.min(system.scale(fontSize) * factor, fontSize * kAppTextScaleLimit);

  @override
  // Flutter keeps this member abstract only for backward compatibility.
  // ignore: deprecated_member_use
  double get textScaleFactor => math.min(system.textScaleFactor * factor, kAppTextScaleLimit);

  @override
  bool operator ==(Object other) => other is AppTextScaler && other.system == system && other.factor == factor;

  @override
  int get hashCode => Object.hash(system, factor);
}

/// The persisted key.
const String kTextScalePrefsKey = 'theme.textScale';

/// Clamps a stored or chosen factor; an unreadable value keeps the default.
double normalizeTextScaleFactor(double? value) {
  if (value == null || !value.isFinite) return kDefaultTextScaleFactor;
  return value.clamp(kMinTextScaleFactor, kMaxTextScaleFactor);
}

/// The app-wide text multiplier, applied above every route.
final class TextScaleController extends Notifier<double> {
  /// The factor slider lands here per drag tick; one sweep is one write at
  /// rest, not up to sixty SQLite upserts (the danmaku style writer's same
  /// rule — the state is already current for the root).
  Timer? _saveDebounce;
  double? _pendingSave;

  @override
  double build() {
    ref.onDispose(() {
      final timer = _saveDebounce;
      _saveDebounce = null;
      timer?.cancel();
      final pending = _pendingSave;
      if (pending != null) {
        unawaited(StoragePrefs.setDouble(kTextScalePrefsKey, pending).catchError((Object _) => false));
      }
    });
    try {
      return normalizeTextScaleFactor(StoragePrefs.getDouble(kTextScalePrefsKey));
    } on Object {
      return kDefaultTextScaleFactor;
    }
  }

  /// The factor applied to every text style.
  double get factor => state;

  /// Stores the factor; the root applies it at once.
  set factor(double value) {
    final normalized = normalizeTextScaleFactor(value);
    if (state == normalized) return;
    state = normalized;
    _pendingSave = normalized;
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 300), () {
      _saveDebounce = null;
      final pending = _pendingSave;
      _pendingSave = null;
      if (pending != null) {
        // The write's own failure (a closed store) lands here, not in a
        // zone — the sibling splash/dynamic-color/keep-screen-on setters
        // take the same shape.
        unawaited(StoragePrefs.setDouble(kTextScalePrefsKey, pending).catchError((Object _) => false));
      }
    });
  }
}

/// The text-scale preference.
final textScaleFactorProvider = NotifierProvider<TextScaleController, double>(TextScaleController.new);
