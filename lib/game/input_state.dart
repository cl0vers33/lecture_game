import 'dart:ui';

/// 双摇杆输入：左半屏移动，右半屏瞄准并自动开火。
class InputState {
  Offset move = Offset.zero;
  Offset aim = Offset.zero;

  bool get shooting => aim.distanceSquared > 0.02;

  void reset() {
    move = Offset.zero;
    aim = Offset.zero;
  }
}
