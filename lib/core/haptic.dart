import 'package:flutter/services.dart';

/// 震动封装：统一开关，避免在 Web 上抛异常。
class Haptics {
  static bool enabled = true;

  static void light() {
    if (!enabled) return;
    _run(HapticFeedback.lightImpact());
  }

  static void medium() {
    if (!enabled) return;
    _run(HapticFeedback.mediumImpact());
  }

  static void heavy() {
    if (!enabled) return;
    _run(HapticFeedback.heavyImpact());
  }

  static void selection() {
    if (!enabled) return;
    _run(HapticFeedback.selectionClick());
  }

  static void _run(Future<void> future) {
    future.catchError((Object _) {});
  }
}
