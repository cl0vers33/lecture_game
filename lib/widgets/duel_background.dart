import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// 漫画风背景：渐变底 + 半调网点 + 速度线 + 斜切分镜块。
class DuelBackground extends StatelessWidget {
  final Color topColor;
  final Color bottomColor;
  final Color accent;
  final bool showDots;

  const DuelBackground({
    super.key,
    this.topColor = AppColors.bg,
    this.bottomColor = AppColors.bgDeep,
    this.accent = AppColors.gold,
    this.showDots = true,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _DuelBackgroundPainter(
          topColor: topColor,
          bottomColor: bottomColor,
          accent: accent,
          showDots: showDots,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _DuelBackgroundPainter extends CustomPainter {
  final Color topColor;
  final Color bottomColor;
  final Color accent;
  final bool showDots;

  _DuelBackgroundPainter({
    required this.topColor,
    required this.bottomColor,
    required this.accent,
    required this.showDots,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [topColor, bottomColor],
        ).createShader(rect),
    );

    // 巨大的斜切分镜块
    final blockPaint = Paint()..color = Colors.white.withValues(alpha: 0.025);
    canvas.save();
    canvas.translate(size.width * 0.72, size.height * 0.12);
    canvas.rotate(-0.35);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset.zero,
        width: size.width * 1.1,
        height: size.height * 0.55,
      ),
      blockPaint,
    );
    canvas.restore();

    canvas.save();
    canvas.translate(-size.width * 0.15, size.height * 0.88);
    canvas.rotate(0.5);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset.zero,
        width: size.width * 0.9,
        height: size.height * 0.3,
      ),
      Paint()..color = accent.withValues(alpha: 0.05),
    );
    canvas.restore();

    // 光晕
    final glowCenter = Offset(size.width * 0.8, size.height * 0.16);
    canvas.drawCircle(
      glowCenter,
      size.width * 0.55,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                accent.withValues(alpha: 0.16),
                accent.withValues(alpha: 0.0),
              ],
            ).createShader(
              Rect.fromCircle(center: glowCenter, radius: size.width * 0.55),
            ),
    );

    if (showDots) {
      _paintHalftone(
        canvas,
        Rect.fromLTWH(0, 0, size.width * 0.6, size.height * 0.45),
        Colors.white.withValues(alpha: 0.055),
      );
      _paintHalftone(
        canvas,
        Rect.fromLTWH(
          size.width * 0.45,
          size.height * 0.6,
          size.width * 0.55,
          size.height * 0.4,
        ),
        accent.withValues(alpha: 0.04),
      );
    }

    // 速度线
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..strokeWidth = 1.2;
    for (var i = 0; i < 14; i++) {
      final y = size.height * 0.55 + i * size.height * 0.033;
      canvas.drawLine(
        Offset(size.width * 0.02 + i * 4, y),
        Offset(size.width * 0.42 + i * 2, y - size.height * 0.18),
        linePaint,
      );
    }

    // 暗角
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.45)],
          stops: const [0.55, 1.0],
        ).createShader(rect),
    );
  }

  void _paintHalftone(Canvas canvas, Rect area, Color color) {
    final paint = Paint()..color = color;
    const gap = 11.0;
    final rows = (area.height / gap).ceil();
    final cols = (area.width / gap).ceil();
    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        final dx = area.left + col * gap + (row.isEven ? 0 : gap / 2);
        final dy = area.top + row * gap;
        final wave = 0.55 + 0.45 * math.sin((col + row) * 0.6);
        canvas.drawCircle(Offset(dx, dy), 1.4 * wave, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DuelBackgroundPainter oldDelegate) =>
      oldDelegate.topColor != topColor ||
      oldDelegate.bottomColor != bottomColor ||
      oldDelegate.accent != accent ||
      oldDelegate.showDots != showDots;
}
