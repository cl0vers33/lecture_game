import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../game/enemy_defs.dart';
import '../game/item_defs.dart';

/// 通用心形路径，HUD 与掉落物共用。
Path heartPath(Rect rect) {
  final w = rect.width;
  final h = rect.height;
  final path = Path();
  path.moveTo(rect.center.dx, rect.bottom);
  path.cubicTo(
    rect.left - w * 0.1,
    rect.center.dy,
    rect.left + w * 0.02,
    rect.top - h * 0.12,
    rect.center.dx - w * 0.26,
    rect.top + h * 0.2,
  );
  path.cubicTo(
    rect.center.dx - w * 0.12,
    rect.top,
    rect.center.dx - w * 0.02,
    rect.top + h * 0.12,
    rect.center.dx,
    rect.top + h * 0.3,
  );
  path.cubicTo(
    rect.center.dx + w * 0.02,
    rect.top + h * 0.12,
    rect.center.dx + w * 0.12,
    rect.top,
    rect.center.dx + w * 0.26,
    rect.top + h * 0.2,
  );
  path.cubicTo(
    rect.right - w * 0.02,
    rect.top - h * 0.12,
    rect.right + w * 0.1,
    rect.center.dy,
    rect.center.dx,
    rect.bottom,
  );
  path.close();
  return path;
}

/// 道具图标：全部用 Canvas 绘制，图鉴、商店、掉落共用同一套形状。
void paintItemGlyph(Canvas canvas, Rect rect, ItemDef item) {
  final center = rect.center;
  final size = rect.shortestSide;
  final fill = Paint()..color = item.color;
  final dark = Paint()..color = Color.lerp(item.color, Colors.black, 0.45)!;
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = size * 0.055
    ..strokeJoin = StrokeJoin.round
    ..color = AppColors.ink;
  final glow = Paint()..color = item.color.withValues(alpha: 0.22);

  canvas.drawCircle(center, size * 0.44, glow);

  switch (item.icon) {
    case ItemIcon.blade:
      final blade = Path()
        ..moveTo(center.dx - size * 0.02, center.dy - size * 0.34)
        ..lineTo(center.dx + size * 0.16, center.dy - size * 0.3)
        ..lineTo(center.dx + size * 0.06, center.dy + size * 0.22)
        ..lineTo(center.dx - size * 0.1, center.dy + size * 0.2)
        ..close();
      canvas.drawPath(blade, fill);
      canvas.drawPath(blade, stroke);
      canvas.drawLine(
        Offset(center.dx - size * 0.2, center.dy + size * 0.28),
        Offset(center.dx, center.dy + size * 0.24),
        Paint()
          ..color = dark.color
          ..strokeWidth = size * 0.08
          ..strokeCap = StrokeCap.round,
      );
      break;
    case ItemIcon.gear:
      canvas.save();
      canvas.translate(center.dx, center.dy);
      for (var i = 0; i < 8; i++) {
        canvas.save();
        canvas.rotate(i * math.pi / 4);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(0, -size * 0.3),
              width: size * 0.12,
              height: size * 0.18,
            ),
            Radius.circular(size * 0.02),
          ),
          fill,
        );
        canvas.restore();
      }
      canvas.drawCircle(center, size * 0.22, fill);
      canvas.drawCircle(center, size * 0.22, stroke);
      canvas.drawCircle(
        Offset.zero,
        size * 0.08,
        Paint()..color = AppColors.ink,
      );
      canvas.restore();
      break;
    case ItemIcon.boot:
      final boot = Path()
        ..moveTo(center.dx - size * 0.16, center.dy - size * 0.3)
        ..lineTo(center.dx + size * 0.04, center.dy - size * 0.3)
        ..lineTo(center.dx + size * 0.06, center.dy + size * 0.04)
        ..lineTo(center.dx + size * 0.3, center.dy + size * 0.1)
        ..lineTo(center.dx + size * 0.3, center.dy + size * 0.26)
        ..lineTo(center.dx - size * 0.18, center.dy + size * 0.26)
        ..close();
      canvas.drawPath(boot, fill);
      canvas.drawPath(boot, stroke);
      canvas.drawLine(
        Offset(center.dx - size * 0.14, center.dy - size * 0.1),
        Offset(center.dx + size * 0.04, center.dy - size * 0.1),
        Paint()
          ..color = AppColors.ink.withValues(alpha: 0.5)
          ..strokeWidth = size * 0.04,
      );
      break;
    case ItemIcon.split:
      for (final offset in [
        Offset(-size * 0.14, 0),
        Offset(size * 0.14, 0),
        Offset(0, size * 0.2),
      ]) {
        canvas.drawCircle(center + offset, size * 0.12, fill);
        canvas.drawCircle(center + offset, size * 0.12, stroke);
      }
      break;
    case ItemIcon.pierce:
      final arrow = Path()
        ..moveTo(center.dx - size * 0.32, center.dy + size * 0.26)
        ..lineTo(center.dx + size * 0.3, center.dy - size * 0.26)
        ..lineTo(center.dx + size * 0.12, center.dy - size * 0.05)
        ..lineTo(center.dx + size * 0.26, center.dy + size * 0.1)
        ..close();
      canvas.drawPath(arrow, fill);
      canvas.drawPath(arrow, stroke);
      break;
    case ItemIcon.blob:
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: size * 0.56,
          height: size * 0.44,
        ),
        fill,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: size * 0.56,
          height: size * 0.44,
        ),
        stroke,
      );
      canvas.drawCircle(
        center + Offset(-size * 0.1, -size * 0.08),
        size * 0.07,
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
      break;
    case ItemIcon.capsule:
      final rect = Rect.fromCenter(
        center: center,
        width: size * 0.42,
        height: size * 0.62,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(size * 0.21)),
        fill,
      );
      canvas.save();
      canvas.clipRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(size * 0.21)),
      );
      canvas.drawRect(
        Rect.fromLTRB(rect.left, rect.top, rect.right, center.dy),
        Paint()..color = Colors.white.withValues(alpha: 0.72),
      );
      canvas.restore();
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(size * 0.21)),
        stroke,
      );
      break;
    case ItemIcon.spray:
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center + Offset(0, size * 0.06),
            width: size * 0.26,
            height: size * 0.42,
          ),
          Radius.circular(size * 0.04),
        ),
        fill,
      );
      canvas.drawRect(
        Rect.fromCenter(
          center: center + Offset(0, -size * 0.2),
          width: size * 0.1,
          height: size * 0.14,
        ),
        dark,
      );
      for (var i = 0; i < 4; i++) {
        canvas.drawCircle(
          center +
              Offset(
                size * 0.18 + i * size * 0.05,
                -size * 0.22 + i * size * 0.05,
              ),
          size * 0.02,
          Paint()..color = item.color,
        );
      }
      break;
    case ItemIcon.fang:
      for (final dir in [-1.0, 1.0]) {
        final fang = Path()
          ..moveTo(center.dx + dir * size * 0.2, center.dy - size * 0.26)
          ..lineTo(center.dx + dir * size * 0.04, center.dy + size * 0.28)
          ..lineTo(center.dx + dir * size * 0.02, center.dy - size * 0.2)
          ..close();
        canvas.drawPath(fang, fill);
        canvas.drawPath(fang, stroke);
      }
      break;
    case ItemIcon.chip:
      final rect = Rect.fromCenter(
        center: center,
        width: size * 0.4,
        height: size * 0.4,
      );
      canvas.drawRect(rect, dark);
      canvas.drawRect(rect, stroke);
      final pin = Paint()
        ..color = item.color
        ..strokeWidth = size * 0.035;
      for (var i = 0; i < 3; i++) {
        final offset = (i - 1) * size * 0.12;
        canvas.drawLine(
          Offset(rect.left, center.dy + offset),
          Offset(rect.left - size * 0.09, center.dy + offset),
          pin,
        );
        canvas.drawLine(
          Offset(rect.right, center.dy + offset),
          Offset(rect.right + size * 0.09, center.dy + offset),
          pin,
        );
      }
      canvas.drawCircle(center, size * 0.06, Paint()..color = item.color);
      break;
    case ItemIcon.magnet:
      final path = Path()
        ..moveTo(center.dx - size * 0.24, center.dy - size * 0.26)
        ..lineTo(center.dx - size * 0.24, center.dy + size * 0.04)
        ..quadraticBezierTo(
          center.dx - size * 0.24,
          center.dy + size * 0.3,
          center.dx,
          center.dy + size * 0.3,
        )
        ..quadraticBezierTo(
          center.dx + size * 0.24,
          center.dy + size * 0.3,
          center.dx + size * 0.24,
          center.dy + size * 0.04,
        )
        ..lineTo(center.dx + size * 0.24, center.dy - size * 0.26);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = size * 0.16
          ..strokeCap = StrokeCap.round
          ..color = item.color,
      );
      canvas.drawLine(
        Offset(center.dx - size * 0.24, center.dy - size * 0.26),
        Offset(center.dx - size * 0.24, center.dy - size * 0.1),
        Paint()
          ..strokeWidth = size * 0.16
          ..color = Colors.white.withValues(alpha: 0.8),
      );
      canvas.drawLine(
        Offset(center.dx + size * 0.24, center.dy - size * 0.26),
        Offset(center.dx + size * 0.24, center.dy - size * 0.1),
        Paint()
          ..strokeWidth = size * 0.16
          ..color = Colors.white.withValues(alpha: 0.8),
      );
      break;
    case ItemIcon.vortex:
      for (var i = 0; i < 3; i++) {
        final radius = size * (0.1 + i * 0.1);
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius),
          i * 1.2,
          math.pi * 1.3,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = size * 0.05
            ..strokeCap = StrokeCap.round
            ..color = item.color.withValues(alpha: 1 - i * 0.2),
        );
      }
      break;
    case ItemIcon.shield:
      final shield = Path()
        ..moveTo(center.dx, center.dy - size * 0.32)
        ..lineTo(center.dx + size * 0.26, center.dy - size * 0.2)
        ..lineTo(center.dx + size * 0.26, center.dy + size * 0.06)
        ..quadraticBezierTo(
          center.dx + size * 0.24,
          center.dy + size * 0.28,
          center.dx,
          center.dy + size * 0.34,
        )
        ..quadraticBezierTo(
          center.dx - size * 0.24,
          center.dy + size * 0.28,
          center.dx - size * 0.26,
          center.dy + size * 0.06,
        )
        ..lineTo(center.dx - size * 0.26, center.dy - size * 0.2)
        ..close();
      canvas.drawPath(shield, fill);
      canvas.drawPath(shield, stroke);
      break;
    case ItemIcon.thorn:
      final star = Path();
      for (var i = 0; i < 16; i++) {
        final angle = -math.pi / 2 + i * math.pi / 8;
        final radius = i.isEven ? size * 0.34 : size * 0.14;
        final point =
            center + Offset(math.cos(angle), math.sin(angle)) * radius;
        if (i == 0) {
          star.moveTo(point.dx, point.dy);
        } else {
          star.lineTo(point.dx, point.dy);
        }
      }
      star.close();
      canvas.drawPath(star, fill);
      canvas.drawPath(star, stroke);
      break;
    case ItemIcon.rage:
      final flame = Path()
        ..moveTo(center.dx, center.dy - size * 0.36)
        ..quadraticBezierTo(
          center.dx + size * 0.3,
          center.dy - size * 0.02,
          center.dx + size * 0.2,
          center.dy + size * 0.2,
        )
        ..quadraticBezierTo(
          center.dx + size * 0.1,
          center.dy + size * 0.34,
          center.dx,
          center.dy + size * 0.34,
        )
        ..quadraticBezierTo(
          center.dx - size * 0.32,
          center.dy + size * 0.28,
          center.dx - size * 0.22,
          center.dy + size * 0.06,
        )
        ..quadraticBezierTo(
          center.dx - size * 0.14,
          center.dy - size * 0.12,
          center.dx - size * 0.02,
          center.dy - size * 0.16,
        )
        ..close();
      canvas.drawPath(flame, fill);
      canvas.drawPath(flame, stroke);
      canvas.drawCircle(
        center + Offset(0, size * 0.14),
        size * 0.07,
        Paint()..color = Colors.white.withValues(alpha: 0.65),
      );
      break;
    case ItemIcon.battery:
      final body = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center + Offset(0, size * 0.04),
          width: size * 0.36,
          height: size * 0.56,
        ),
        Radius.circular(size * 0.06),
      );
      canvas.drawRRect(body, fill);
      canvas.drawRRect(body, stroke);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center + Offset(0, -size * 0.3),
            width: size * 0.16,
            height: size * 0.1,
          ),
          Radius.circular(size * 0.02),
        ),
        dark,
      );
      final bolt = Path()
        ..moveTo(center.dx + size * 0.05, center.dy - size * 0.16)
        ..lineTo(center.dx - size * 0.08, center.dy + size * 0.04)
        ..lineTo(center.dx + size * 0.01, center.dy + size * 0.04)
        ..lineTo(center.dx - size * 0.05, center.dy + size * 0.2)
        ..lineTo(center.dx + size * 0.1, center.dy - size * 0.02)
        ..lineTo(center.dx + size * 0.01, center.dy - size * 0.02)
        ..close();
      canvas.drawPath(bolt, Paint()..color = AppColors.ink);
      break;
    case ItemIcon.feather:
      final feather = Path()
        ..moveTo(center.dx - size * 0.2, center.dy + size * 0.3)
        ..quadraticBezierTo(
          center.dx - size * 0.34,
          center.dy - size * 0.06,
          center.dx + size * 0.02,
          center.dy - size * 0.32,
        )
        ..quadraticBezierTo(
          center.dx + size * 0.24,
          center.dy - size * 0.12,
          center.dx + size * 0.16,
          center.dy + size * 0.1,
        )
        ..quadraticBezierTo(
          center.dx + size * 0.04,
          center.dy + size * 0.3,
          center.dx - size * 0.2,
          center.dy + size * 0.3,
        )
        ..close();
      canvas.drawPath(feather, fill);
      canvas.drawPath(feather, stroke);
      canvas.drawLine(
        Offset(center.dx - size * 0.16, center.dy + size * 0.26),
        Offset(center.dx + size * 0.08, center.dy - size * 0.24),
        Paint()
          ..color = AppColors.ink.withValues(alpha: 0.55)
          ..strokeWidth = size * 0.045
          ..strokeCap = StrokeCap.round,
      );
      break;
    case ItemIcon.coil:
      for (var i = 0; i < 3; i++) {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: size * (0.12 + i * 0.09)),
          -math.pi * 0.8,
          math.pi * 1.5,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = size * 0.07
            ..strokeCap = StrokeCap.round
            ..color = i == 1 ? dark.color : item.color,
        );
      }
      canvas.drawCircle(center, size * 0.08, Paint()..color = AppColors.ink);
      break;
  }
}

class ItemGlyph extends StatelessWidget {
  final ItemDef item;
  final double size;

  const ItemGlyph({super.key, required this.item, this.size = 34});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _ItemGlyphPainter(item)),
    );
  }
}

class _ItemGlyphPainter extends CustomPainter {
  final ItemDef item;

  _ItemGlyphPainter(this.item);

  @override
  void paint(Canvas canvas, Size size) =>
      paintItemGlyph(canvas, Offset.zero & size, item);

  @override
  bool shouldRepaint(covariant _ItemGlyphPainter oldDelegate) =>
      oldDelegate.item.id != item.id;
}

/// 敌人图标：与局内造型使用同一组轮廓，便于图鉴辨认。
void paintEnemyGlyph(Canvas canvas, Rect rect, EnemyKind kind, Color color) {
  final center = rect.center;
  final size = rect.shortestSide;
  final fill = Paint()..color = color;
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = size * 0.055
    ..color = AppColors.ink;

  switch (kind) {
    case EnemyKind.chaser:
      final path = Path();
      for (var i = 0; i < 12; i++) {
        final angle = i * math.pi / 6;
        final radius = size * (i.isEven ? 0.32 : 0.18);
        final point =
            center + Offset(math.cos(angle), math.sin(angle)) * radius;
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      path.close();
      canvas.drawPath(path, fill);
      canvas.drawPath(path, stroke);
      break;
    case EnemyKind.shooter:
      canvas.drawOval(
        Rect.fromCenter(center: center, width: size * 0.5, height: size * 0.62),
        fill,
      );
      canvas.drawOval(
        Rect.fromCenter(center: center, width: size * 0.5, height: size * 0.62),
        stroke,
      );
      canvas.drawCircle(center, size * 0.13, Paint()..color = AppColors.ink);
      canvas.drawCircle(
        center + Offset(-size * 0.04, -size * 0.04),
        size * 0.045,
        Paint()..color = Colors.white,
      );
      break;
    case EnemyKind.charger:
      final path = Path()
        ..moveTo(center.dx, center.dy - size * 0.34)
        ..lineTo(center.dx + size * 0.3, center.dy + size * 0.24)
        ..lineTo(center.dx, center.dy + size * 0.12)
        ..lineTo(center.dx - size * 0.3, center.dy + size * 0.24)
        ..close();
      canvas.drawPath(path, fill);
      canvas.drawPath(path, stroke);
      break;
    case EnemyKind.exploder:
      canvas.drawCircle(center, size * 0.3, fill);
      canvas.drawCircle(center, size * 0.3, stroke);
      for (var i = 0; i < 5; i++) {
        final angle = i * math.pi * 2 / 5;
        canvas.drawCircle(
          center + Offset(math.cos(angle), math.sin(angle)) * size * 0.33,
          size * 0.04,
          Paint()..color = AppColors.gold,
        );
      }
      break;
    case EnemyKind.splitter:
      canvas.drawCircle(center, size * 0.32, fill);
      canvas.drawCircle(center, size * 0.32, stroke);
      canvas.drawCircle(
        center,
        size * 0.12,
        Paint()..color = Colors.white.withValues(alpha: 0.6),
      );
      canvas.drawCircle(
        center + Offset(size * 0.1, 0),
        size * 0.1,
        Paint()..color = AppColors.ink.withValues(alpha: 0.3),
      );
      break;
    case EnemyKind.tank:
      final rect = Rect.fromCenter(
        center: center,
        width: size * 0.58,
        height: size * 0.58,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(size * 0.12)),
        fill,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(size * 0.12)),
        stroke,
      );
      canvas.drawLine(
        Offset(rect.left + size * 0.08, center.dy),
        Offset(rect.right - size * 0.08, center.dy),
        Paint()
          ..color = AppColors.ink.withValues(alpha: 0.5)
          ..strokeWidth = size * 0.04,
      );
      break;
    case EnemyKind.sniper:
      canvas.drawCircle(center, size * 0.26, stroke);
      canvas.drawCircle(center, size * 0.14, fill);
      final cross = Paint()
        ..color = color
        ..strokeWidth = size * 0.05
        ..strokeCap = StrokeCap.round;
      for (final axis in [const Offset(1, 0), const Offset(0, 1)]) {
        canvas.drawLine(
          center + axis * size * 0.3,
          center + axis * size * 0.43,
          cross,
        );
        canvas.drawLine(
          center - axis * size * 0.3,
          center - axis * size * 0.43,
          cross,
        );
      }
      canvas.drawCircle(center, size * 0.04, Paint()..color = Colors.white);
      break;
    case EnemyKind.orbiter:
      canvas.drawCircle(center, size * 0.3, stroke);
      canvas.drawCircle(center, size * 0.14, fill);
      canvas.drawCircle(center + Offset(size * 0.3, 0), size * 0.07, fill);
      canvas.drawCircle(
        center + Offset(-size * 0.3, 0),
        size * 0.07,
        Paint()..color = color.withValues(alpha: 0.55),
      );
      break;
    case EnemyKind.healer:
      canvas.drawCircle(
        center,
        size * 0.32,
        Paint()..color = color.withValues(alpha: 0.32),
      );
      canvas.drawCircle(center, size * 0.32, stroke);
      final bar = Paint()
        ..color = color
        ..strokeWidth = size * 0.13
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        center - Offset(size * 0.17, 0),
        center + Offset(size * 0.17, 0),
        bar,
      );
      canvas.drawLine(
        center - Offset(0, size * 0.17),
        center + Offset(0, size * 0.17),
        bar,
      );
      break;
    case EnemyKind.bomber:
      final bombCenter = center + Offset(0, size * 0.05);
      canvas.drawCircle(bombCenter, size * 0.26, fill);
      canvas.drawCircle(bombCenter, size * 0.26, stroke);
      canvas.drawCircle(
        bombCenter + Offset(-size * 0.08, -size * 0.08),
        size * 0.06,
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
      final fuse = Paint()
        ..color = AppColors.ink
        ..strokeWidth = size * 0.04
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        bombCenter + Offset(size * 0.12, -size * 0.24),
        bombCenter + Offset(size * 0.24, -size * 0.36),
        fuse,
      );
      canvas.drawCircle(
        bombCenter + Offset(size * 0.24, -size * 0.36),
        size * 0.06,
        Paint()..color = AppColors.gold,
      );
      break;
  }
}

class EnemyGlyph extends StatelessWidget {
  final EnemyKind kind;
  final Color color;
  final double size;

  const EnemyGlyph({
    super.key,
    required this.kind,
    required this.color,
    this.size = 34,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _EnemyGlyphPainter(kind: kind, color: color),
      ),
    );
  }
}

class _EnemyGlyphPainter extends CustomPainter {
  final EnemyKind kind;
  final Color color;

  _EnemyGlyphPainter({required this.kind, required this.color});

  @override
  void paint(Canvas canvas, Size size) =>
      paintEnemyGlyph(canvas, Offset.zero & size, kind, color);

  @override
  bool shouldRepaint(covariant _EnemyGlyphPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.color != color;
}

/// Boss 图标：同心圆环 + 核心。
class BossGlyph extends StatelessWidget {
  final BossSpec spec;
  final double size;

  const BossGlyph({super.key, required this.spec, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _BossGlyphPainter(spec.color)),
    );
  }
}

class _BossGlyphPainter extends CustomPainter {
  final Color color;

  _BossGlyphPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * 0.44;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.shortestSide * 0.05
        ..color = color,
    );
    canvas.drawCircle(
      center,
      radius * 0.66,
      Paint()..color = color.withValues(alpha: 0.35),
    );
    final diamond = Path()
      ..moveTo(center.dx, center.dy - radius * 0.5)
      ..lineTo(center.dx + radius * 0.38, center.dy)
      ..lineTo(center.dx, center.dy + radius * 0.5)
      ..lineTo(center.dx - radius * 0.38, center.dy)
      ..close();
    canvas.drawPath(diamond, Paint()..color = color);
    canvas.drawPath(
      diamond,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.shortestSide * 0.04
        ..color = AppColors.ink,
    );
  }

  @override
  bool shouldRepaint(covariant _BossGlyphPainter oldDelegate) =>
      oldDelegate.color != color;
}
