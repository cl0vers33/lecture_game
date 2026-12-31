import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/glyphs.dart';
import 'dungeon.dart';
import 'entities.dart';
import 'enemy_defs.dart';
import 'game_world.dart';

/// 把整局游戏画在一张画布上：房间、墙、门、角色、弹幕、特效。
class GamePainter extends CustomPainter {
  GamePainter(this.world) : super(repaint: world);

  final GameWorld world;

  @override
  void paint(Canvas canvas, Size size) {
    _paintBackdrop(canvas, size);
    canvas.save();
    if (world.shake > 0.3) {
      final t = world.time;
      canvas.translate(
        math.sin(t * 92) * world.shake * 0.55,
        math.cos(t * 71) * world.shake * 0.55,
      );
    }
    _paintRoom(canvas, size);
    _paintObstacles(canvas);
    _paintCameras(canvas);
    _paintPickups(canvas);
    _paintBullets(canvas, fromPlayer: false);
    _paintEnemies(canvas);
    _paintBoss(canvas);
    _paintBossMechanics(canvas);
    _paintPlayer(canvas);
    _paintBullets(canvas, fromPlayer: true);
    _paintShockwaves(canvas);
    _paintParticles(canvas);
    _paintFloats(canvas);
    _paintVignette(canvas, size);
    canvas.restore();
  }

  Color get _accent => switch (world.room.type) {
    RoomType.start => AppColors.sp,
    RoomType.combat => AppColors.magenta,
    RoomType.shop => AppColors.gold,
    RoomType.treasure => AppColors.good,
    RoomType.boss => const Color(0xFFFF5A5A),
  };

  Color get _floorColor => switch (world.room.type) {
    RoomType.start => const Color(0xFF121A26),
    RoomType.combat => const Color(0xFF1C1226),
    RoomType.shop => const Color(0xFF1E1A10),
    RoomType.treasure => const Color(0xFF0F1E22),
    RoomType.boss => const Color(0xFF24101A),
  };

  void _paintBackdrop(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1B1327), Color(0xFF09060F)],
        ).createShader(Offset.zero & size),
    );
  }

  void _paintRoom(Canvas canvas, Size size) {
    final field = world.field;
    canvas.drawRect(field, Paint()..color = _floorColor);

    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 1;
    const tile = 64.0;
    for (var x = field.left; x < field.right; x += tile) {
      canvas.drawLine(Offset(x, field.top), Offset(x, field.bottom), line);
    }
    for (var y = field.top; y < field.bottom; y += tile) {
      canvas.drawLine(Offset(field.left, y), Offset(field.right, y), line);
    }

    // 半调网点
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.05);
    for (var y = field.top + 14; y < field.bottom; y += 30) {
      for (var x = field.left + 14; x < field.right; x += 30) {
        canvas.drawCircle(Offset(x, y), 1.1, dot);
      }
    }

    // 房间中央的淡淡印记
    final mark = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = _accent.withValues(alpha: 0.14);
    canvas.drawCircle(field.center, 54, mark);
    canvas.drawLine(
      field.center - const Offset(70, 0),
      field.center + const Offset(70, 0),
      mark,
    );
    canvas.drawLine(
      field.center - const Offset(0, 70),
      field.center + const Offset(0, 70),
      mark,
    );

    // 墙体
    final wallPaint = Paint()..color = const Color(0xFF0B0712);
    canvas.drawRect(Rect.fromLTRB(0, 0, size.width, field.top), wallPaint);
    canvas.drawRect(
      Rect.fromLTRB(0, field.bottom, size.width, size.height),
      wallPaint,
    );
    canvas.drawRect(
      Rect.fromLTRB(0, field.top, field.left, field.bottom),
      wallPaint,
    );
    canvas.drawRect(
      Rect.fromLTRB(field.right, field.top, size.width, field.bottom),
      wallPaint,
    );

    // 内沿霓虹线
    canvas.drawRect(
      field,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = _accent.withValues(alpha: 0.55),
    );
    canvas.drawRect(
      field.deflate(7),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = _accent.withValues(alpha: 0.16),
    );

    // 四角装饰
    for (final corner in [
      field.topLeft,
      field.topRight,
      field.bottomLeft,
      field.bottomRight,
    ]) {
      canvas.drawCircle(
        corner,
        3.2,
        Paint()..color = _accent.withValues(alpha: 0.8),
      );
    }

    _paintRoomSigil(canvas);
    _paintDoors(canvas);
  }

  void _paintRoomSigil(Canvas canvas) {
    final center = world.field.center;
    final limit = world.field.shortestSide * 0.4;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = _accent.withValues(alpha: 0.09);
    switch (world.room.type) {
      case RoomType.start:
      case RoomType.combat:
        break;
      case RoomType.shop:
        for (var i = 1; i <= 3; i++) {
          canvas.drawCircle(center, limit * i / 3, paint);
        }
        break;
      case RoomType.treasure:
        for (var i = 1; i <= 3; i++) {
          final radius = limit * i / 3;
          final diamond = Path()
            ..moveTo(center.dx, center.dy - radius)
            ..lineTo(center.dx + radius * 0.72, center.dy)
            ..lineTo(center.dx, center.dy + radius)
            ..lineTo(center.dx - radius * 0.72, center.dy)
            ..close();
          canvas.drawPath(diamond, paint);
        }
        break;
      case RoomType.boss:
        for (var i = 1; i <= 4; i++) {
          canvas.drawCircle(center, limit * i / 4, paint);
        }
        for (var i = 0; i < 8; i++) {
          final angle = i * math.pi / 4;
          final direction = Offset(math.cos(angle), math.sin(angle));
          canvas.drawLine(
            center + direction * (limit * 0.35),
            center + direction * (limit * 0.95),
            paint,
          );
        }
        break;
    }
  }

  void _paintDoors(Canvas canvas) {
    for (final dir in RoomDir.values) {
      final link = world.room.linked(dir);
      if (link == null) continue;
      final rect = world.doorRect(dir);
      canvas.drawRect(rect, Paint()..color = _floorColor);
      final frame = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = world.doorsLocked
            ? _accent.withValues(alpha: 0.3)
            : _accent.withValues(
                alpha: 0.6 + 0.32 * (0.5 + 0.5 * math.sin(world.time * 2.8)),
              );
      canvas.drawLine(rect.topLeft, rect.bottomLeft, frame);
      canvas.drawLine(rect.topRight, rect.bottomRight, frame);

      if (world.doorsLocked) {
        final bar = Paint()
          ..color = AppColors.magenta.withValues(alpha: 0.7)
          ..strokeWidth = 4;
        final center = rect.center;
        for (var i = -1; i <= 1; i++) {
          canvas.drawLine(
            center + Offset(i * 14 - 10, -14),
            center + Offset(i * 14 + 10, 14),
            bar,
          );
        }
      }
    }
  }

  void _paintObstacles(Canvas canvas) {
    for (final obstacle in world.obstacles) {
      final rect = Rect.fromCircle(
        center: obstacle.pos,
        radius: obstacle.radius,
      );
      canvas.drawCircle(
        obstacle.pos + const Offset(3, 4),
        obstacle.radius,
        Paint()..color = Colors.black.withValues(alpha: 0.45),
      );
      canvas.drawCircle(
        obstacle.pos,
        obstacle.radius,
        Paint()..color = const Color(0xFF2B2338),
      );
      canvas.drawCircle(
        obstacle.pos,
        obstacle.radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = AppColors.ink,
      );
      canvas.drawArc(
        rect,
        math.pi * 1.1,
        math.pi * 0.7,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white.withValues(alpha: 0.14),
      );
      canvas.drawLine(
        obstacle.pos + Offset(-obstacle.radius * 0.4, -2),
        obstacle.pos + Offset(obstacle.radius * 0.2, obstacle.radius * 0.5),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.35)
          ..strokeWidth = 1.6,
      );
    }
  }

  void _paintCameras(Canvas canvas) {
    for (final camera in world.cameras) {
      if (!camera.alive) continue;
      final active = camera.cooldown > 0;
      final color = active ? const Color(0xFFFF5A5A) : const Color(0xFFFFD54F);
      const range = 208.0;
      const half = 0.42;

      final cone = Path()
        ..moveTo(camera.pos.dx, camera.pos.dy)
        ..arcTo(
          Rect.fromCircle(center: camera.pos, radius: range),
          camera.angle - half,
          half * 2,
          false,
        )
        ..close();
      canvas.drawPath(
        cone,
        Paint()
          ..color = color.withValues(
            alpha: active ? 0.16 : 0.08 + camera.alert * 0.16,
          ),
      );

      final edge = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = color.withValues(alpha: 0.28);
      for (final sign in [-1.0, 1.0]) {
        final angle = camera.angle + half * sign;
        canvas.drawLine(
          camera.pos,
          camera.pos + Offset(math.cos(angle), math.sin(angle)) * range,
          edge,
        );
      }

      // 机身
      canvas.drawCircle(
        camera.pos,
        15,
        Paint()..color = color.withValues(alpha: 0.16),
      );
      canvas.drawCircle(camera.pos, 10, Paint()..color = AppColors.ink);
      canvas.drawCircle(
        camera.pos,
        10,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = color,
      );
      canvas.drawCircle(camera.pos, 4.4, Paint()..color = color);
      canvas.drawLine(
        camera.pos,
        camera.pos +
            Offset(math.cos(camera.angle), math.sin(camera.angle)) * 16,
        Paint()
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: 0.8),
      );

      if (!active && camera.alert > 0.03) {
        canvas.drawArc(
          Rect.fromCircle(center: camera.pos, radius: 17),
          -math.pi / 2,
          math.pi * 2 * (camera.alert / 1.1).clamp(0.0, 1.0),
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..color = color,
        );
      }
    }
  }

  void _paintPickups(Canvas canvas) {
    for (final pickup in world.pickups) {
      final bob = math.sin(pickup.bob) * 3;
      switch (pickup.kind) {
        case PickupKind.coin:
          final center = pickup.pos + Offset(0, bob);
          canvas.drawCircle(
            center,
            9,
            Paint()..color = Colors.black.withValues(alpha: 0.35),
          );
          canvas.drawCircle(center, 7, Paint()..color = AppColors.gold);
          canvas.drawCircle(
            center,
            4.6,
            Paint()..color = const Color(0xFFFFE79B),
          );
          canvas.drawCircle(
            center,
            7,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6
              ..color = AppColors.ink,
          );
          break;
        case PickupKind.heart:
          final center = pickup.pos + Offset(0, bob);
          final path = heartPath(
            Rect.fromCenter(center: center, width: 24, height: 22),
          );
          canvas.drawPath(path, Paint()..color = AppColors.hp);
          canvas.drawPath(
            path,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = AppColors.ink,
          );
          break;
        case PickupKind.item:
          _paintPedestal(canvas, pickup, bob);
          break;
        case PickupKind.echo:
          _paintEcho(canvas, pickup, bob);
          break;
        case PickupKind.event:
          _paintEventPedestal(canvas, pickup, bob);
          break;
        case PickupKind.portal:
          _paintPortal(canvas, pickup.pos);
          break;
      }
    }
  }

  void _paintPedestal(Canvas canvas, Pickup pickup, double bob) {
    final base = pickup.pos;
    final plate = Rect.fromCenter(
      center: base + const Offset(0, 14),
      width: 54,
      height: 16,
    );
    canvas.drawOval(
      plate.translate(2, 4),
      Paint()..color = Colors.black.withValues(alpha: 0.4),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(plate, const Radius.circular(4)),
      Paint()..color = const Color(0xFF332A44),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(plate, const Radius.circular(4)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = AppColors.ink,
    );
    final item = pickup.item!;
    final glyphRect = Rect.fromCircle(
      center: base + Offset(0, -8 + bob),
      radius: 20,
    );
    paintItemGlyph(canvas, glyphRect, item);
    if (pickup.cost > 0) {
      _paintText(
        canvas,
        '${pickup.cost}',
        base + const Offset(0, 34),
        color: AppColors.gold,
        size: 12,
      );
    }
  }

  void _paintEcho(Canvas canvas, Pickup pickup, double bob) {
    final kind = pickup.echoKind;
    if (kind == null) return;
    final spec = kEnemySpecs[kind]!;
    final center = pickup.pos + Offset(0, bob);
    canvas.drawCircle(
      center,
      24,
      Paint()
        ..shader = RadialGradient(
          colors: [spec.color.withValues(alpha: 0.4), Colors.transparent],
        ).createShader(Rect.fromCircle(center: center, radius: 24)),
    );
    canvas.drawCircle(center, 11, Paint()..color = AppColors.ink);
    paintEnemyGlyph(
      canvas,
      Rect.fromCircle(center: center, radius: 7.4),
      kind,
      spec.color,
    );
    canvas.drawCircle(
      center,
      11,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = spec.color,
    );
  }

  void _paintEventPedestal(Canvas canvas, Pickup pickup, double bob) {
    final base = pickup.pos;
    final plate = Rect.fromCenter(
      center: base + const Offset(0, 14),
      width: 58,
      height: 16,
    );
    canvas.drawOval(
      plate.translate(2, 4),
      Paint()..color = Colors.black.withValues(alpha: 0.4),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(plate, const Radius.circular(4)),
      Paint()..color = const Color(0xFF332A44),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(plate, const Radius.circular(4)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = AppColors.ink,
    );

    final center = base + Offset(0, -8 + bob);
    final item = pickup.item;
    if (item != null) {
      paintItemGlyph(canvas, Rect.fromCircle(center: center, radius: 18), item);
    } else {
      final heart = heartPath(
        Rect.fromCenter(center: center, width: 26, height: 24),
      );
      canvas.drawPath(heart, Paint()..color = AppColors.hp);
      canvas.drawPath(
        heart,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = AppColors.ink,
      );
    }

    final label = pickup.eventLabel;
    if (label != null) {
      _paintText(
        canvas,
        label,
        base + const Offset(0, -40),
        color: AppColors.text,
        size: 10,
      );
    }
    if (pickup.cost > 0) {
      _paintText(
        canvas,
        '${pickup.cost}',
        base + const Offset(0, 34),
        color: AppColors.gold,
        size: 12,
      );
    }
  }

  void _paintPortal(Canvas canvas, Offset center) {
    final t = world.time;
    canvas.drawCircle(
      center,
      40,
      Paint()
        ..shader = RadialGradient(
          colors: [AppColors.sp.withValues(alpha: 0.35), Colors.transparent],
        ).createShader(Rect.fromCircle(center: center, radius: 40)),
    );
    for (var i = 0; i < 3; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: 20 + i * 8),
        t * (1.2 + i * 0.4),
        math.pi * 1.3,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 - i * 0.6
          ..strokeCap = StrokeCap.round
          ..color = AppColors.sp.withValues(alpha: 0.9 - i * 0.2),
      );
    }
    canvas.drawCircle(center, 10, Paint()..color = Colors.white);
    canvas.drawCircle(
      center,
      18,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.sp,
    );
  }

  void _paintEnemies(Canvas canvas) {
    for (final enemy in world.enemies) {
      _paintEnemy(canvas, enemy);
    }
  }

  void _paintEnemy(Canvas canvas, Enemy enemy) {
    final center = enemy.pos;
    final color = enemy.spec.color;
    final radius = enemy.radius;

    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(2, radius * 0.75),
        width: radius * 1.7,
        height: radius * 0.6,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );

    Paint fill() => Paint()..color = color;
    Paint outline({double width = 2.6}) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round
      ..color = AppColors.ink;

    switch (enemy.spec.kind) {
      case EnemyKind.chaser:
        final path = Path();
        final spin = world.time * 1.4;
        for (var i = 0; i < 12; i++) {
          final angle = spin + i * math.pi / 6;
          final r = i.isEven ? radius * 1.15 : radius * 0.72;
          final point = center + Offset(math.cos(angle), math.sin(angle)) * r;
          if (i == 0) {
            path.moveTo(point.dx, point.dy);
          } else {
            path.lineTo(point.dx, point.dy);
          }
        }
        path.close();
        canvas.drawPath(path, fill());
        canvas.drawPath(path, outline());
        canvas.drawCircle(
          center,
          radius * 0.26,
          Paint()..color = AppColors.ink,
        );
        canvas.drawCircle(
          center + Offset(-1, -1),
          radius * 0.1,
          Paint()..color = Colors.white,
        );
        break;
      case EnemyKind.shooter:
        final hexagon = Path();
        for (var i = 0; i < 6; i++) {
          final angle = i * math.pi / 3 - math.pi / 2;
          final point =
              center + Offset(math.cos(angle), math.sin(angle)) * radius;
          if (i == 0) {
            hexagon.moveTo(point.dx, point.dy);
          } else {
            hexagon.lineTo(point.dx, point.dy);
          }
        }
        hexagon.close();
        canvas.drawPath(hexagon, fill());
        canvas.drawPath(hexagon, outline());
        final eyeDir = normalizeTo(world.player.pos - center);
        final eye = center + eyeDir * radius * 0.36;
        canvas.drawCircle(eye, radius * 0.3, Paint()..color = Colors.white);
        canvas.drawCircle(eye, radius * 0.16, Paint()..color = AppColors.ink);
        break;
      case EnemyKind.charger:
        if (enemy.winding) {
          canvas.drawLine(
            center,
            world.player.pos,
            Paint()
              ..color = AppColors.magenta.withValues(alpha: 0.45)
              ..strokeWidth = 2,
          );
        }
        final dir = normalizeTo(world.player.pos - center);
        final path = Path()
          ..moveTo(
            center.dx + dir.dx * radius * 1.3,
            center.dy + dir.dy * radius * 1.3,
          )
          ..lineTo(
            center.dx - dir.dy * radius * 0.9 - dir.dx * radius * 0.5,
            center.dy + dir.dx * radius * 0.9 - dir.dy * radius * 0.5,
          )
          ..lineTo(
            center.dx + dir.dy * radius * 0.9 - dir.dx * radius * 0.5,
            center.dy - dir.dx * radius * 0.9 - dir.dy * radius * 0.5,
          )
          ..close();
        canvas.drawPath(
          path,
          Paint()..color = enemy.winding ? AppColors.magenta : color,
        );
        canvas.drawPath(path, outline());
        break;
      case EnemyKind.exploder:
        final pulse = 1 + math.sin(world.time * 8) * 0.08;
        final path = Path()
          ..addOval(Rect.fromCircle(center: center, radius: radius * pulse));
        canvas.drawPath(path, fill());
        canvas.drawPath(path, outline());
        for (var i = 0; i < 5; i++) {
          final angle = i * math.pi * 2 / 5 + world.time;
          canvas.drawCircle(
            center + Offset(math.cos(angle), math.sin(angle)) * radius * 0.8,
            radius * 0.12,
            Paint()..color = AppColors.gold,
          );
        }
        canvas.drawCircle(center, radius * 0.3, Paint()..color = AppColors.ink);
        break;
      case EnemyKind.splitter:
        canvas.drawCircle(center, radius, fill());
        canvas.drawCircle(center, radius, outline());
        canvas.drawCircle(
          center + Offset(radius * 0.28, 0),
          radius * 0.3,
          Paint()..color = Colors.white.withValues(alpha: 0.35),
        );
        canvas.drawCircle(
          center,
          radius * 0.16,
          Paint()..color = AppColors.ink,
        );
        break;
      case EnemyKind.tank:
        final rect = Rect.fromCenter(
          center: center,
          width: radius * 1.9,
          height: radius * 1.9,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(radius * 0.3)),
          fill(),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(radius * 0.3)),
          outline(),
        );
        canvas.drawLine(
          Offset(rect.left + 8, center.dy),
          Offset(rect.right - 8, center.dy),
          Paint()
            ..color = AppColors.ink.withValues(alpha: 0.55)
            ..strokeWidth = 2,
        );
        canvas.drawCircle(
          center,
          radius * 0.22,
          Paint()..color = AppColors.gold,
        );
        break;
      case EnemyKind.sniper:
        final aimDir = normalizeTo(world.player.pos - center);
        if (enemy.winding) {
          canvas.drawLine(
            center,
            world.player.pos,
            Paint()
              ..color = color.withValues(alpha: 0.5)
              ..strokeWidth = 1.6,
          );
        }
        final tip = center + aimDir * radius * 1.2;
        final back = center - aimDir * radius * 0.75;
        final perp = Offset(-aimDir.dy, aimDir.dx);
        final body = Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(
            back.dx + perp.dx * radius * 0.8,
            back.dy + perp.dy * radius * 0.8,
          )
          ..lineTo(
            back.dx - perp.dx * radius * 0.8,
            back.dy - perp.dy * radius * 0.8,
          )
          ..close();
        canvas.drawPath(body, fill());
        canvas.drawPath(body, outline());
        canvas.drawCircle(
          center,
          radius * 0.46,
          Paint()..color = AppColors.ink,
        );
        canvas.drawCircle(
          center,
          radius * 0.24,
          Paint()..color = enemy.winding ? AppColors.magenta : color,
        );
        break;
      case EnemyKind.orbiter:
        final spin = world.time * 2.4;
        canvas.drawCircle(center, radius * 0.58, fill());
        canvas.drawCircle(center, radius * 0.58, outline());
        canvas.drawCircle(center, radius * 0.2, Paint()..color = AppColors.ink);
        for (var i = 0; i < 3; i++) {
          final angle = spin + i * math.pi * 2 / 3;
          final dot =
              center + Offset(math.cos(angle), math.sin(angle)) * radius * 1.1;
          canvas.drawCircle(dot, radius * 0.19, Paint()..color = color);
          canvas.drawCircle(dot, radius * 0.19, outline(width: 1.6));
        }
        break;
      case EnemyKind.healer:
        if (enemy.pulse > 0) {
          canvas.drawCircle(
            center,
            radius * (1.1 + (1 - enemy.pulse) * 1.5),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..color = AppColors.good.withValues(alpha: enemy.pulse * 0.7),
          );
        }
        canvas.drawCircle(
          center,
          radius,
          Paint()..color = color.withValues(alpha: 0.45),
        );
        canvas.drawCircle(center, radius, outline());
        canvas.drawCircle(
          center,
          radius * 0.72,
          Paint()..color = color.withValues(alpha: 0.5),
        );
        final cross = Paint()
          ..color = Colors.white.withValues(alpha: 0.9)
          ..strokeWidth = radius * 0.28
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          center - Offset(radius * 0.42, 0),
          center + Offset(radius * 0.42, 0),
          cross,
        );
        canvas.drawLine(
          center - Offset(0, radius * 0.42),
          center + Offset(0, radius * 0.42),
          cross,
        );
        break;
      case EnemyKind.bomber:
        final glow = 0.5 + 0.5 * math.sin(world.time * 10);
        canvas.drawCircle(center, radius, fill());
        canvas.drawCircle(center, radius, outline());
        canvas.drawCircle(
          center + Offset(-radius * 0.3, -radius * 0.32),
          radius * 0.24,
          Paint()..color = Colors.white.withValues(alpha: 0.5),
        );
        canvas.drawLine(
          center + Offset(radius * 0.5, -radius * 0.72),
          center + Offset(radius * 0.92, -radius * 1.12),
          Paint()
            ..color = AppColors.ink
            ..strokeWidth = 2.2
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(
          center + Offset(radius * 0.92, -radius * 1.12),
          radius * (0.14 + 0.1 * glow),
          Paint()..color = AppColors.gold.withValues(alpha: 0.9),
        );
        break;
    }

    if (enemy.elite) {
      canvas.drawCircle(
        center,
        radius + 5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = AppColors.gold.withValues(alpha: 0.85),
      );
      final starCenter = center + Offset(radius * 0.95, -radius * 0.95);
      final star = Path();
      for (var i = 0; i < 8; i++) {
        final angle = -math.pi / 2 + i * math.pi / 4;
        final r = i.isEven ? radius * 0.26 : radius * 0.12;
        final point = starCenter + Offset(math.cos(angle), math.sin(angle)) * r;
        if (i == 0) {
          star.moveTo(point.dx, point.dy);
        } else {
          star.lineTo(point.dx, point.dy);
        }
      }
      star.close();
      canvas.drawPath(star, Paint()..color = AppColors.gold);
    }

    if (enemy.modifier != EnemyModifier.none) {
      final modColor = switch (enemy.modifier) {
        EnemyModifier.shielded => const Color(0xFF64D8FF),
        EnemyModifier.swift => const Color(0xFFFFE066),
        EnemyModifier.volatile => const Color(0xFFFF7043),
        EnemyModifier.regen => const Color(0xFF69E08A),
        EnemyModifier.none => Colors.white,
      };
      if (enemy.shield > 0 && enemy.maxShield > 0) {
        final ratio = (enemy.shield / enemy.maxShield).clamp(0.0, 1.0);
        canvas.drawCircle(
          center,
          radius + 4,
          Paint()..color = modColor.withValues(alpha: 0.12),
        );
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius + 4),
          -math.pi / 2,
          math.pi * 2 * ratio,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..color = modColor.withValues(alpha: 0.9),
        );
      }
      final marker = center + Offset(-radius * 0.95, -radius * 0.95);
      final symbol = Paint()
        ..color = modColor
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      switch (enemy.modifier) {
        case EnemyModifier.shielded:
          final diamond = Path()
            ..moveTo(marker.dx, marker.dy - 4.5)
            ..lineTo(marker.dx + 4, marker.dy)
            ..lineTo(marker.dx, marker.dy + 4.5)
            ..lineTo(marker.dx - 4, marker.dy)
            ..close();
          canvas.drawPath(diamond, Paint()..color = modColor);
          break;
        case EnemyModifier.swift:
          for (var i = 0; i < 2; i++) {
            canvas.drawLine(
              marker + Offset(-5 + i * 5, -3),
              marker + Offset(-1 + i * 5, 0),
              symbol,
            );
            canvas.drawLine(
              marker + Offset(-1 + i * 5, 0),
              marker + Offset(-5 + i * 5, 3),
              symbol,
            );
          }
          break;
        case EnemyModifier.volatile:
          final pulse = 0.6 + 0.4 * math.sin(world.time * 9);
          canvas.drawCircle(marker, 4.4 * pulse, Paint()..color = modColor);
          canvas.drawCircle(
            marker,
            6.6,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2
              ..color = modColor.withValues(alpha: 0.55),
          );
          break;
        case EnemyModifier.regen:
          canvas.drawLine(
            marker - const Offset(4.5, 0),
            marker + const Offset(4.5, 0),
            symbol,
          );
          canvas.drawLine(
            marker - const Offset(0, 4.5),
            marker + const Offset(0, 4.5),
            symbol,
          );
          break;
        case EnemyModifier.none:
          break;
      }
    }

    if (enemy.hitFlash > 0) {
      canvas.drawCircle(
        center,
        radius * 1.05,
        Paint()..color = Colors.white.withValues(alpha: enemy.hitFlash * 0.7),
      );
    }

    if (enemy.hp < enemy.maxHp) {
      final barWidth = radius * 1.8;
      final barRect = Rect.fromLTWH(
        center.dx - barWidth / 2,
        center.dy - radius - 10,
        barWidth,
        4,
      );
      canvas.drawRect(barRect, Paint()..color = AppColors.ink);
      canvas.drawRect(
        Rect.fromLTWH(barRect.left, barRect.top, barWidth * enemy.hpRatio, 4),
        Paint()..color = enemy.elite ? AppColors.gold : AppColors.magenta,
      );
    }
  }

  void _paintBoss(Canvas canvas) {
    final boss = world.boss;
    if (boss == null) return;
    final center = boss.pos;
    final radius = boss.radius;
    final color = boss.spec.color;

    canvas.drawCircle(
      center,
      radius * 1.9,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.24), Colors.transparent],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 1.9)),
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(3, radius * 0.8),
        width: radius * 2,
        height: radius * 0.6,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.4),
    );

    for (var i = 0; i < 3; i++) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(world.time * (0.5 + i * 0.35) * (i.isEven ? 1 : -1));
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: radius * (1.1 + i * 0.18)),
        0,
        math.pi * 1.2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 - i * 0.6
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: 0.55 - i * 0.12),
      );
      canvas.restore();
    }

    canvas.drawCircle(
      center,
      radius,
      Paint()..color = color.withValues(alpha: 0.9),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = AppColors.ink,
    );
    canvas.drawCircle(
      center,
      radius * 0.58,
      Paint()..color = Color.lerp(color, Colors.black, 0.4)!,
    );
    final diamond = Path()
      ..moveTo(center.dx, center.dy - radius * 0.46)
      ..lineTo(center.dx + radius * 0.34, center.dy)
      ..lineTo(center.dx, center.dy + radius * 0.46)
      ..lineTo(center.dx - radius * 0.34, center.dy)
      ..close();
    canvas.drawPath(
      diamond,
      Paint()..color = Colors.white.withValues(alpha: 0.9),
    );

    if (boss.summonFlash > 0) {
      canvas.drawCircle(
        center,
        radius * (1.3 + (1 - boss.summonFlash) * 1.4),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = color.withValues(alpha: boss.summonFlash * 0.8),
      );
    }

    if (boss.hitFlash > 0) {
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = Colors.white.withValues(alpha: boss.hitFlash * 0.5),
      );
    }
  }

  void _paintBossMechanics(Canvas canvas) {
    final target = world.boss;
    if (target == null || !target.alive) return;
    final color = target.spec.color;

    // 低频者：蓄力圈
    if (target.charging) {
      final pulse = 0.5 + 0.5 * math.sin(world.time * 14);
      final radius = target.radius + 12 + pulse * 14;
      canvas.drawCircle(
        target.pos,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [color.withValues(alpha: 0.22), Colors.transparent],
          ).createShader(Rect.fromCircle(center: target.pos, radius: radius)),
      );
      canvas.drawCircle(
        target.pos,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = color.withValues(alpha: 0.75),
      );
      for (var i = 0; i < 2; i++) {
        canvas.drawCircle(
          target.pos,
          radius + 10 + i * 14 + pulse * 10,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = color.withValues(alpha: 0.25 - i * 0.08),
        );
      }
    }

    // 镜面：反射护盾
    if (target.reflectTimer > 0) {
      final path = Path();
      for (var i = 0; i < 6; i++) {
        final angle = world.time * 0.7 + i * math.pi / 3;
        final point =
            target.pos +
            Offset(math.cos(angle), math.sin(angle)) * (target.radius + 18);
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      path.close();
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.1));
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = color.withValues(alpha: 0.85),
      );
    }

    // 熵：引力坍缩
    final well = target.pullPos;
    if (target.pullTimer > 0 && well != null) {
      final progress = (1 - target.pullTimer / 2.2).clamp(0.0, 1.0);
      final radius = 120 - 70 * progress;
      canvas.drawCircle(
        well,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.black.withValues(alpha: 0.9),
              color.withValues(alpha: 0.32),
              Colors.transparent,
            ],
            stops: const [0, 0.5, 1],
          ).createShader(Rect.fromCircle(center: well, radius: radius)),
      );
      for (var i = 0; i < 3; i++) {
        canvas.drawArc(
          Rect.fromCircle(center: well, radius: 18 + i * 14),
          world.time * (2.2 + i * 0.6),
          math.pi * 1.4,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..color = color.withValues(alpha: 0.75 - i * 0.18),
        );
      }
      canvas.drawCircle(
        well,
        5,
        Paint()..color = Colors.white.withValues(alpha: 0.8),
      );
      final toPlayer = world.player.pos - well;
      if (toPlayer.distance > 20) {
        final direction = normalizeTo(toPlayer);
        canvas.drawLine(
          well,
          world.player.pos - direction * (world.player.radius + 4),
          Paint()
            ..strokeWidth = 1.4
            ..color = color.withValues(alpha: 0.3),
        );
      }
    }
  }

  void _paintPlayer(Canvas canvas) {
    final player = world.player;
    final center = player.pos;
    if (player.invuln > 0 && (world.time * 20).floor().isEven) {
      return;
    }
    final color = world.agent.color;
    final accent = world.agent.accent;
    final aim = player.aim.distance < 0.001
        ? const Offset(1, 0)
        : normalizeTo(player.aim);
    final move = player.moveDir;
    final moving = move.distance > 0.05;
    final walk = player.walkPhase;
    final swing = math.sin(walk);
    final bob = moving ? Offset(0, math.sin(walk * 2) * 0.9) : Offset.zero;

    // 影子
    canvas.drawOval(
      Rect.fromCenter(
        center: center + const Offset(2, 12),
        width: 32,
        height: 12,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.42),
    );

    if (player.overloadActive) {
      final pulse = 0.5 + 0.5 * math.sin(world.time * 12);
      final glowRadius = player.radius + 15 + pulse * 6;
      canvas.drawCircle(
        center,
        glowRadius,
        Paint()
          ..shader = RadialGradient(
            colors: [accent.withValues(alpha: 0.42), Colors.transparent],
          ).createShader(Rect.fromCircle(center: center, radius: glowRadius)),
      );
      canvas.drawCircle(
        center,
        player.radius + 8,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = accent.withValues(alpha: 0.85),
      );
    }

    if (player.shield > 0) {
      canvas.drawCircle(
        center,
        player.radius + 9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..color = AppColors.sp.withValues(alpha: 0.85),
      );
      canvas.drawCircle(
        center,
        player.radius + 6,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = AppColors.sp.withValues(alpha: 0.35),
      );
    }

    // 披风：朝移动反方向飘动
    final back = moving ? -normalizeTo(move) : -aim;
    final perp = Offset(-back.dy, back.dx);
    final sway = moving ? swing * 3 : 0.0;
    final cape = Path()
      ..moveTo(
        center.dx + perp.dx * 8 + back.dx * 2,
        center.dy + perp.dy * 8 + back.dy * 2,
      )
      ..quadraticBezierTo(
        center.dx + back.dx * 18 + perp.dx * (3 + sway),
        center.dy + back.dy * 18 + perp.dy * (3 + sway),
        center.dx - perp.dx * 8 + back.dx * 2,
        center.dy - perp.dy * 8 + back.dy * 2,
      )
      ..close();
    canvas.drawPath(
      cape,
      Paint()
        ..color = Color.lerp(color, Colors.black, 0.2)!.withValues(alpha: 0.72),
    );
    canvas.drawPath(
      cape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = AppColors.ink.withValues(alpha: 0.85),
    );

    // 局部坐标：+x 指向瞄准方向
    canvas.save();
    canvas.translate(center.dx + bob.dx, center.dy + bob.dy);
    canvas.rotate(math.atan2(aim.dy, aim.dx));

    // 双腿：随走路摆动
    final legPaint = Paint()
      ..color = Color.lerp(color, Colors.black, 0.42)!
      ..strokeWidth = 4.6
      ..strokeCap = StrokeCap.round;
    final legSwing = moving ? swing * 3.2 : 0.0;
    canvas.drawLine(
      const Offset(-1, -4.5),
      Offset(-7 + legSwing, -5),
      legPaint,
    );
    canvas.drawLine(const Offset(-1, 4.5), Offset(-7 - legSwing, 5), legPaint);

    // 躯干
    final torso = Rect.fromCenter(center: Offset.zero, width: 21, height: 19);
    final bodyPath = Path()..addOval(torso);
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(color, Colors.white, 0.24)!,
            color,
            Color.lerp(color, Colors.black, 0.32)!,
          ],
          stops: const [0, 0.55, 1],
        ).createShader(torso),
    );
    canvas.drawPath(
      bodyPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = AppColors.ink,
    );

    // 胸口能量徽记
    canvas.drawCircle(
      const Offset(2, 0),
      3.2,
      Paint()..color = accent.withValues(alpha: 0.9),
    );

    // 双臂
    final armPaint = Paint()
      ..color = Color.lerp(color, Colors.black, 0.1)!
      ..strokeWidth = 4.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(2, -6), const Offset(8, -10), armPaint);
    const gunArmEnd = Offset(12, 8);
    canvas.drawLine(const Offset(2, 6), gunArmEnd, armPaint);

    // 武器
    final gunPaint = Paint()
      ..color = AppColors.ink
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(gunArmEnd, const Offset(21, 8), gunPaint);
    canvas.drawLine(
      const Offset(18, 8),
      const Offset(18, 12),
      Paint()
        ..color = AppColors.ink
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(const Offset(21, 8), 1.8, Paint()..color = accent);

    // 头部
    const headCenter = Offset(4, 0);
    const headRadius = 6.4;
    canvas.drawCircle(
      headCenter,
      headRadius,
      Paint()..color = Color.lerp(color, Colors.white, 0.44)!,
    );
    canvas.drawCircle(
      headCenter,
      headRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = AppColors.ink,
    );

    // 头发（后脑一圈）
    canvas.drawArc(
      Rect.fromCircle(center: headCenter, radius: headRadius + 1),
      math.pi * 0.6,
      math.pi * 1.4,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round
        ..color = Color.lerp(accent, Colors.black, 0.35)!,
    );

    // 面罩 / 眼光
    canvas.drawLine(
      headCenter + const Offset(3.2, -3.2),
      headCenter + const Offset(5.2, 3.2),
      Paint()
        ..color = accent
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );

    // 枪口火光
    if (player.muzzle > 0) {
      const tip = Offset(23, 8);
      canvas.drawCircle(
        tip,
        8 * player.muzzle + 2,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
      canvas.drawCircle(
        tip,
        14 * player.muzzle,
        Paint()..color = accent.withValues(alpha: 0.32),
      );
    }

    canvas.restore();

    if (player.hitFlash > 0) {
      canvas.drawCircle(
        center,
        player.radius + 3,
        Paint()..color = Colors.white.withValues(alpha: player.hitFlash * 0.55),
      );
    }
  }

  void _paintBullets(Canvas canvas, {required bool fromPlayer}) {
    for (final bullet in world.bullets) {
      if (bullet.fromPlayer != fromPlayer) continue;
      if (bullet.bomb) {
        final pulse = 0.5 + 0.5 * math.sin(world.time * 16);
        canvas.drawCircle(
          bullet.pos,
          bullet.radius * 2.8,
          Paint()..color = bullet.color.withValues(alpha: 0.14),
        );
        canvas.drawCircle(
          bullet.pos,
          bullet.radius + 3 + pulse * 2,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = bullet.color.withValues(alpha: 0.55),
        );
        canvas.drawCircle(
          bullet.pos,
          bullet.radius,
          Paint()..color = bullet.color,
        );
        canvas.drawCircle(
          bullet.pos,
          bullet.radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = AppColors.ink,
        );
        canvas.drawCircle(
          bullet.pos,
          bullet.radius * 0.5,
          Paint()..color = AppColors.gold.withValues(alpha: 0.5 + 0.5 * pulse),
        );
        continue;
      }
      final direction = normalizeTo(bullet.velocity);
      canvas.drawLine(
        bullet.pos - direction * bullet.radius * 5.5,
        bullet.pos,
        Paint()
          ..color = bullet.color.withValues(alpha: 0.3)
          ..strokeWidth = bullet.radius * 1.25
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        bullet.pos,
        bullet.radius * 2.4,
        Paint()..color = bullet.color.withValues(alpha: 0.18),
      );
      canvas.drawCircle(
        bullet.pos,
        bullet.radius,
        Paint()..color = bullet.color,
      );
      if (fromPlayer) {
        canvas.drawCircle(
          bullet.pos,
          bullet.radius * 0.48,
          Paint()..color = Colors.white.withValues(alpha: 0.9),
        );
      } else {
        canvas.drawCircle(
          bullet.pos,
          bullet.radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = AppColors.ink.withValues(alpha: 0.8),
        );
      }
    }
  }

  void _paintParticles(Canvas canvas) {
    for (final particle in world.particles) {
      final alpha = (particle.life / particle.maxLife).clamp(0.0, 1.0);
      canvas.drawCircle(
        particle.pos,
        particle.size * (0.6 + alpha * 0.6),
        Paint()..color = particle.color.withValues(alpha: alpha),
      );
    }
  }

  void _paintFloats(Canvas canvas) {
    for (final text in world.floats) {
      final alpha = (text.life / text.maxLife).clamp(0.0, 1.0);
      _paintText(
        canvas,
        text.text,
        text.pos,
        color: text.color.withValues(alpha: alpha),
        size: text.size,
      );
    }
  }

  void _paintShockwaves(Canvas canvas) {
    for (final wave in world.shockwaves) {
      final alpha = (1 - wave.progress).clamp(0.0, 1.0);
      canvas.drawCircle(
        wave.pos,
        wave.maxRadius * wave.progress,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = wave.width * alpha + 0.5
          ..color = wave.color.withValues(alpha: alpha * 0.85),
      );
    }
  }

  void _paintVignette(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: 0.9,
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.55)],
          stops: const [0.55, 1],
        ).createShader(rect),
    );
    if (world.player.hpRatio <= 0.35 && !world.dead) {
      final pulse = 0.22 + 0.16 * (0.5 + 0.5 * math.sin(world.time * 6));
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            radius: 0.78,
            colors: [
              Colors.transparent,
              AppColors.hp.withValues(alpha: pulse),
            ],
            stops: const [0.42, 1],
          ).createShader(rect),
      );
    }
  }

  void _paintText(
    Canvas canvas,
    String text,
    Offset position, {
    required Color color,
    double size = 13,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w900,
          color: color,
          shadows: const [
            Shadow(
              color: AppColors.ink,
              offset: Offset(1.5, 1.5),
              blurRadius: 0,
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      position - Offset(painter.width / 2, painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) =>
      oldDelegate.world != world;
}

Offset normalizeTo(Offset vector) {
  final length = vector.distance;
  if (length < 0.0001) return Offset.zero;
  return vector / length;
}
