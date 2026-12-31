import 'package:flutter/material.dart';

/// 覆盖在页面上的细密扫描线，营造纸质漫画 / CRT 的质感。
class ScanLines extends StatelessWidget {
  final double opacity;

  const ScanLines({super.key, this.opacity = 0.045});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _ScanLinePainter(opacity),
        size: Size.infinite,
      ),
    );
  }
}

class _ScanLinePainter extends CustomPainter {
  final double opacity;

  _ScanLinePainter(this.opacity);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black.withValues(alpha: opacity);
    for (var y = 0.0; y < size.height; y += 3) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ScanLinePainter oldDelegate) =>
      oldDelegate.opacity != opacity;
}
