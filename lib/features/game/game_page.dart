import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio_manager.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../data/repositories/record_repository.dart';
import '../../game/agent_defs.dart';
import '../../game/difficulty.dart';
import '../../game/dungeon.dart';
import '../../game/enemy_defs.dart';
import '../../game/game_painter.dart';
import '../../game/game_world.dart';
import '../../game/input_state.dart';
import '../../widgets/glyphs.dart';
import '../../widgets/manga_frame.dart';
import '../result/result_page.dart';

class GamePage extends ConsumerStatefulWidget {
  final AgentDef agent;
  final Difficulty difficulty;

  const GamePage({
    super.key,
    required this.agent,
    this.difficulty = Difficulty.hard,
  });

  @override
  ConsumerState<GamePage> createState() => _GamePageState();
}

class _GamePageState extends ConsumerState<GamePage>
    with SingleTickerProviderStateMixin {
  late GameWorld world;
  late final Ticker _ticker;
  final InputState _input = InputState();
  late final _JoystickModel _sticks = _JoystickModel(_input);
  final FocusNode _focus = FocusNode();
  final Set<LogicalKeyboardKey> _keys = {};
  Duration _last = Duration.zero;
  bool _paused = false;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    world = _createWorld();
    _ticker = createTicker(_onTick)..start();
    // 战斗时隐藏系统栏，避免导航栏遮罩在手机屏幕上压出一条灰带。
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  GameWorld _createWorld() => GameWorld(
    agent: widget.agent,
    audio: ref.read(audioManagerProvider),
    difficulty: widget.difficulty,
  );

  @override
  void dispose() {
    _ticker.dispose();
    _focus.dispose();
    _sticks.dispose();
    world.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    // 限制单帧步长：从后台切回前台时 elapsed 会突然跳变，
    // 过大步长会让角色/子弹直接穿过墙体，这里截断到 50ms。
    final rawDt = _last == Duration.zero
        ? 0.016
        : (elapsed - _last).inMicroseconds / 1000000;
    final dt = rawDt.clamp(0.0, 0.05);
    _last = elapsed;
    if (_paused) return;
    _applyKeyboard();
    world.update(dt, _input);
    if (!_navigated && (world.dead || world.victory)) {
      _navigated = true;
      _finish();
    }
  }

  void _applyKeyboard() {
    if (!_sticks.left.active) {
      var dx = 0.0;
      var dy = 0.0;
      if (_keys.contains(LogicalKeyboardKey.keyA)) dx -= 1;
      if (_keys.contains(LogicalKeyboardKey.keyD)) dx += 1;
      if (_keys.contains(LogicalKeyboardKey.keyW)) dy -= 1;
      if (_keys.contains(LogicalKeyboardKey.keyS)) dy += 1;
      _input.move = Offset(dx, dy);
    }
    if (!_sticks.right.active) {
      var dx = 0.0;
      var dy = 0.0;
      if (_keys.contains(LogicalKeyboardKey.arrowLeft)) dx -= 1;
      if (_keys.contains(LogicalKeyboardKey.arrowRight)) dx += 1;
      if (_keys.contains(LogicalKeyboardKey.arrowUp)) dy -= 1;
      if (_keys.contains(LogicalKeyboardKey.arrowDown)) dy += 1;
      _input.aim = Offset(dx, dy);
    }
  }

  void _finish() {
    final result = world.buildResult();
    ref.read(runRecordRepositoryProvider).add(RunRecord.fromResult(result));
    ref.invalidate(runRecordsProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => ResultPage(result: result)),
      );
    });
  }

  void _togglePause() {
    if (_navigated) return;
    setState(() => _paused = !_paused);
    _sticks.reset();
    _input.reset();
  }

  void _restart() {
    ref.read(audioManagerProvider).play('click');
    setState(() {
      world.dispose();
      world = _createWorld();
      _input.reset();
      _sticks.reset();
      _keys.clear();
      _last = Duration.zero;
      _paused = false;
      _navigated = false;
    });
  }

  void _quit() {
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDeep,
      body: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent) {
            _keys.add(event.logicalKey);
            return KeyEventResult.handled;
          }
          if (event is KeyUpEvent) {
            _keys.remove(event.logicalKey);
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            world.resize(constraints.biggest);
            // 以手机常见宽度（约 392dp）为基准缩放 HUD 与摇杆，
            // 让大屏手机不至于控件偏小、小屏手机不至于拥挤。
            final shortSide = math.min(
              constraints.maxWidth,
              constraints.maxHeight,
            );
            final scale = (shortSide / 392).clamp(0.85, 1.2);
            _sticks.radius = _JoystickModel.baseRadius * scale;
            return Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (event) => _sticks.onDown(
                event.pointer,
                event.localPosition,
                constraints.biggest,
              ),
              onPointerMove: (event) =>
                  _sticks.onMove(event.pointer, event.localPosition),
              onPointerUp: (event) => _sticks.onUp(event.pointer),
              onPointerCancel: (event) => _sticks.onUp(event.pointer),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(painter: GamePainter(world)),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _sticks,
                        builder: (context, _) =>
                            CustomPaint(painter: _StickPainter(_sticks)),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: AnimatedBuilder(
                      animation: world,
                      builder: (context, _) => _Hud(
                        world: world,
                        onPause: _togglePause,
                        scale: scale,
                      ),
                    ),
                  ),
                  if (world.banner != null)
                    Positioned(
                      top: 150 * scale,
                      left: 0,
                      right: 0,
                      child: IgnorePointer(
                        child: AnimatedBuilder(
                          animation: world,
                          builder: (context, _) => Center(
                            child: StrokeText(
                              world.banner!,
                              fontSize: 20 * scale,
                              fill: AppColors.gold,
                              strokeWidth: 4.5 * scale,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (_paused)
                    Positioned.fill(
                      child: _PauseOverlay(
                        onResume: _togglePause,
                        onRestart: _restart,
                        onQuit: _quit,
                        world: world,
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// -------------------------------------------------------------------- 摇杆

class _Stick {
  int? pointer;
  Offset origin = Offset.zero;
  Offset value = Offset.zero;

  bool get active => pointer != null;

  void reset() {
    pointer = null;
    value = Offset.zero;
  }
}

class _JoystickModel extends ChangeNotifier {
  _JoystickModel(this.input);

  /// 基准半径（392dp 宽屏幕下的取值），实际绘制值由外层按屏幕缩放。
  static const double baseRadius = 58;

  final InputState input;
  final _Stick left = _Stick();
  final _Stick right = _Stick();

  /// 手势半径，随屏幕尺寸变化。
  double radius = baseRadius;

  void onDown(int pointer, Offset position, Size screen) {
    if (position.dy < 120 * radius / baseRadius) return;
    final stick = position.dx < screen.width / 2 ? left : right;
    if (stick.active) return;
    stick.pointer = pointer;
    stick.origin = position;
    stick.value = Offset.zero;
    _sync();
  }

  void onMove(int pointer, Offset position) {
    if (left.pointer == pointer) {
      left.value = _vector(position - left.origin);
    } else if (right.pointer == pointer) {
      right.value = _vector(position - right.origin);
    } else {
      return;
    }
    _sync();
  }

  void onUp(int pointer) {
    if (left.pointer == pointer) left.reset();
    if (right.pointer == pointer) right.reset();
    _sync();
  }

  Offset _vector(Offset delta) {
    final vector = delta / radius;
    final length = vector.distance;
    return length > 1 ? vector / length : vector;
  }

  void _sync() {
    input.move = left.value;
    input.aim = right.value;
    notifyListeners();
  }

  void reset() {
    left.reset();
    right.reset();
    _sync();
  }
}

class _StickPainter extends CustomPainter {
  _StickPainter(this.model);

  final _JoystickModel model;

  @override
  void paint(Canvas canvas, Size size) {
    final k = model.radius / _JoystickModel.baseRadius;
    _paintStick(
      canvas,
      model.left,
      fallback: Offset(86 * k, size.height - 104 * k),
      label: '移动',
      color: AppColors.sp,
    );
    _paintStick(
      canvas,
      model.right,
      fallback: Offset(size.width - 86 * k, size.height - 104 * k),
      label: '射击',
      color: AppColors.magenta,
    );
  }

  void _paintStick(
    Canvas canvas,
    _Stick stick, {
    required Offset fallback,
    required String label,
    required Color color,
  }) {
    final center = stick.active ? stick.origin : fallback;
    final radius = model.radius;
    final k = radius / _JoystickModel.baseRadius;
    final alpha = stick.active ? 1.0 : 0.32;

    canvas.drawCircle(
      center,
      radius,
      Paint()..color = Colors.black.withValues(alpha: 0.28 * alpha),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color.withValues(alpha: 0.55 * alpha),
    );
    canvas.drawCircle(
      center,
      radius * 0.62,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = color.withValues(alpha: 0.28 * alpha),
    );

    final knob = center + stick.value * (radius - 22 * k);
    canvas.drawCircle(
      knob,
      19 * k,
      Paint()..color = color.withValues(alpha: 0.9 * alpha),
    );
    canvas.drawCircle(
      knob,
      19 * k,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5 * k
        ..color = AppColors.ink.withValues(alpha: alpha),
    );

    if (!stick.active) {
      final painter = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontSize: 10 * k,
            fontWeight: FontWeight.w800,
            color: color.withValues(alpha: 0.7),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        center - Offset(painter.width / 2, painter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StickPainter oldDelegate) => true;
}

// ---------------------------------------------------------------------- HUD

class _Hud extends StatelessWidget {
  final GameWorld world;
  final VoidCallback onPause;
  final double scale;

  const _Hud({
    required this.world,
    required this.onPause,
    required this.scale,
  });

  @override
  Widget build(BuildContext context) {
    final player = world.player;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(10 * scale, 6 * scale, 10 * scale, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: _Hearts(
                      hp: player.hp,
                      maxHp: player.maxHp,
                      shield: player.shield,
                      scale: scale,
                    ),
                  ),
                ),
                const Spacer(),
                MangaTag(
                  label: trArgs(context, '第 {n} 层 · {room}', {
                    'n': '${world.floor}',
                    'room': tr(context, world.roomLabel),
                  }),
                  color: AppColors.paper,
                  textColor: AppColors.ink,
                ),
                const SizedBox(width: 6),
                _CoinBadge(coins: world.coins),
                IconButton(
                  onPressed: onPause,
                  tooltip: tr(context, '暂停'),
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.pause_circle_filled,
                    color: AppColors.text,
                    size: 26 * scale,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                _OverloadBar(
                  value: player.overload,
                  active: player.overloadActive,
                  scale: scale,
                ),
                SizedBox(width: 8 * scale),
                for (final kind in player.echoes)
                  Padding(
                    padding: EdgeInsets.only(right: 4 * scale),
                    child: EnemyGlyph(
                      kind: kind,
                      color: kEnemySpecs[kind]!.color,
                      size: 17 * scale,
                    ),
                  ),
              ],
            ),
            if (world.boss != null) _BossBar(world: world, scale: scale),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: EdgeInsets.only(top: 6 * scale),
                child: _MiniMap(world: world, scale: scale),
              ),
            ),
            if (world.time < 7)
              Padding(
                padding: EdgeInsets.only(top: 4 * scale),
                child: Text(
                  tr(context, '左半屏拖动移动 · 右半屏拖动射击　（WASD 移动 / 方向键射击）'),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.label.copyWith(fontSize: 9 * scale),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _OverloadBar extends StatelessWidget {
  final double value;
  final bool active;
  final double scale;

  const _OverloadBar({
    required this.value,
    required this.active,
    required this.scale,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = (value / 100).clamp(0.0, 1.0);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          active ? tr(context, '超载!') : tr(context, '超载'),
          style: TextStyle(
            fontSize: 8 * scale,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5,
            color: active ? AppColors.gold : AppColors.textDim,
          ),
        ),
        SizedBox(width: 4 * scale),
        Container(
          width: 78 * scale,
          height: 9 * scale,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.45),
            border: Border.all(color: AppColors.ink, width: 1.6),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: ratio,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: active
                        ? const [AppColors.gold, AppColors.perfect]
                        : const [AppColors.sp, AppColors.magenta],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Hearts extends StatelessWidget {
  final double hp;
  final double maxHp;
  final double shield;
  final double scale;

  const _Hearts({
    required this.hp,
    required this.maxHp,
    required this.shield,
    required this.scale,
  });

  @override
  Widget build(BuildContext context) {
    final hearts = (maxHp / 2).ceil();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < hearts; i++)
          SizedBox(
            width: 21 * scale,
            height: 19 * scale,
            child: CustomPaint(
              painter: _HeartPainter(fill: ((hp - i * 2) / 2).clamp(0.0, 1.0)),
            ),
          ),
        if (shield > 0)
          Padding(
            padding: EdgeInsets.only(left: 4 * scale),
            child: Icon(
              Icons.shield,
              size: 16 * scale,
              color: AppColors.sp.withValues(alpha: 0.9),
            ),
          ),
      ],
    );
  }
}

class _HeartPainter extends CustomPainter {
  _HeartPainter({required this.fill});

  final double fill;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(1, 1, size.width - 2, size.height - 3);
    final path = heartPath(rect);
    canvas.drawPath(
      path,
      Paint()..color = AppColors.ink.withValues(alpha: 0.55),
    );
    if (fill > 0) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 0, size.width * fill, size.height));
      canvas.drawPath(path, Paint()..color = AppColors.hp);
      canvas.restore();
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = AppColors.ink,
    );
  }

  @override
  bool shouldRepaint(covariant _HeartPainter oldDelegate) =>
      oldDelegate.fill != fill;
}

class _CoinBadge extends StatelessWidget {
  final int coins;

  const _CoinBadge({required this.coins});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.6),
        border: Border.all(color: AppColors.gold, width: 1.5),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: AppColors.gold,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '$coins',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: AppColors.gold,
            ),
          ),
        ],
      ),
    );
  }
}

class _BossBar extends StatelessWidget {
  final GameWorld world;
  final double scale;

  const _BossBar({required this.world, required this.scale});

  @override
  Widget build(BuildContext context) {
    final boss = world.boss!;
    return Padding(
      padding: EdgeInsets.only(
        top: 8 * scale,
        left: 6 * scale,
        right: 6 * scale,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                boss.spec.name,
                style: TextStyle(
                  fontSize: 11 * scale,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  color: AppColors.text,
                ),
              ),
              const Spacer(),
              Text(
                boss.spec.title,
                style: TextStyle(
                  fontSize: 8 * scale,
                  color: AppColors.textDim,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          SizedBox(height: 3 * scale),
          Container(
            height: 12 * scale,
            decoration: BoxDecoration(
              color: AppColors.ink,
              border: Border.all(color: AppColors.ink, width: 2),
              borderRadius: BorderRadius.circular(2),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: boss.hpRatio.clamp(0.0, 1.0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        boss.spec.color,
                        Color.lerp(boss.spec.color, Colors.white, 0.35)!,
                      ],
                    ),
                  ),
                  child: SizedBox(height: 12 * scale),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMap extends StatelessWidget {
  final GameWorld world;
  final double scale;

  const _MiniMap({required this.world, required this.scale});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88 * scale,
      height: 88 * scale,
      padding: EdgeInsets.all(4 * scale),
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.55),
        border: Border.all(color: AppColors.textDim.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(2),
      ),
      child: CustomPaint(painter: _MiniMapPainter(world)),
    );
  }
}

class _MiniMapPainter extends CustomPainter {
  _MiniMapPainter(this.world);

  final GameWorld world;

  @override
  void paint(Canvas canvas, Size size) {
    const grid = 7;
    final cell = math.min(size.width, size.height) / grid;
    final visible = world.map.rooms.where(
      (room) => room.visited || room.links.any((next) => next.visited),
    );

    for (final room in visible) {
      for (final next in room.links) {
        if (!next.visited && !room.visited) continue;
        canvas.drawLine(
          Offset((room.gx + 0.5) * cell, (room.gy + 0.5) * cell),
          Offset((next.gx + 0.5) * cell, (next.gy + 0.5) * cell),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.22)
            ..strokeWidth = 1,
        );
      }
    }

    for (final room in visible) {
      final center = Offset((room.gx + 0.5) * cell, (room.gy + 0.5) * cell);
      final rect = Rect.fromCenter(
        center: center,
        width: cell * 0.62,
        height: cell * 0.62,
      );
      Color color;
      if (room == world.room) {
        color = AppColors.gold;
      } else if (room.type == RoomType.boss) {
        color = AppColors.magenta;
      } else if (room.type == RoomType.shop) {
        color = AppColors.gold.withValues(alpha: 0.8);
      } else if (room.type == RoomType.treasure) {
        color = AppColors.good;
      } else if (room.visited) {
        color = Colors.white.withValues(alpha: 0.45);
      } else {
        color = Colors.white.withValues(alpha: 0.14);
      }
      canvas.drawRect(rect, Paint()..color = color);
      if (room == world.room) {
        canvas.drawRect(
          rect.inflate(1.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = AppColors.gold,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MiniMapPainter oldDelegate) => true;
}

class _PauseOverlay extends StatelessWidget {
  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onQuit;
  final GameWorld world;

  const _PauseOverlay({
    required this.onResume,
    required this.onRestart,
    required this.onQuit,
    required this.world,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.72),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: MangaFrame(
              color: AppColors.bg,
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const StrokeText(
                    'PAUSED',
                    fontSize: 30,
                    fill: AppColors.gold,
                    strokeWidth: 6,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    trArgs(context, '第 {n} 层 · 已清空 {m} 个房间', {
                      'n': '${world.floor}',
                      'm': '${world.roomsCleared}',
                    }),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.label.copyWith(fontSize: 10),
                  ),
                  const SizedBox(height: 16),
                  _StatLine(
                    label: tr(context, '难度'),
                    value: tr(context, world.difficultyName),
                  ),
                  _StatLine(label: tr(context, '击杀'), value: '${world.kills}'),
                  _StatLine(label: tr(context, '金币'), value: '${world.coins}'),
                  _StatLine(
                    label: tr(context, '道具'),
                    value: '${world.player.items.length}',
                  ),
                  const SizedBox(height: 18),
                  MangaButton(
                    label: tr(context, '继续探索'),
                    icon: Icons.play_arrow,
                    onTap: onResume,
                  ),
                  const SizedBox(height: 10),
                  MangaButton(
                    label: tr(context, '重新开始'),
                    icon: Icons.refresh,
                    color: AppColors.paper,
                    onTap: onRestart,
                  ),
                  const SizedBox(height: 10),
                  MangaButton(
                    label: tr(context, '放弃并返回'),
                    icon: Icons.logout,
                    color: AppColors.magenta,
                    textColor: AppColors.paper,
                    onTap: onQuit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatLine extends StatelessWidget {
  final String label;
  final String value;

  const _StatLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(label, style: AppTextStyles.label.copyWith(fontSize: 10)),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}
