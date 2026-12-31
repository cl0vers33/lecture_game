import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../core/audio_manager.dart';
import '../core/theme.dart';
import 'agent_defs.dart';
import 'difficulty.dart';
import 'dungeon.dart';
import 'entities.dart';
import 'enemy_defs.dart';
import 'input_state.dart';
import 'item_defs.dart';
import 'math_utils.dart';
import 'run_result.dart';

/// 一局游戏的全部状态与更新逻辑（不依赖 Widget，方便单元测试）。
class GameWorld extends ChangeNotifier {
  GameWorld({
    required this.agent,
    required this.audio,
    this.difficulty = Difficulty.hard,
    int? seed,
  }) : seed = seed ?? DateTime.now().millisecondsSinceEpoch;

  final AgentDef agent;
  final AudioManager audio;
  final Difficulty difficulty;
  final int seed;

  late final math.Random _rng = math.Random(seed);
  late final Player player = _createPlayer();

  Size size = const Size(720, 1000);
  Rect field = const Rect.fromLTWH(wall, wall, 720 - wall * 2, 1000 - wall * 2);

  late FloorMap map;
  late RoomNode room;

  final List<Enemy> enemies = [];
  final List<Bullet> bullets = [];
  final List<Pickup> pickups = [];
  final List<Obstacle> obstacles = [];
  final List<SecurityCamera> cameras = [];
  final List<Particle> particles = [];
  final List<FloatText> floats = [];
  final List<Shockwave> shockwaves = [];
  Boss? boss;
  double _dustTimer = 0;

  int floor = 1;
  int coins = 0;
  int kills = 0;
  int roomsCleared = 0;
  int hitsTaken = 0;
  double damageDealt = 0;
  double time = 0;
  double shake = 0;
  double flash = 0;
  double bannerTimer = 0;
  String? banner;
  bool dead = false;
  bool victory = false;

  static const double wall = 38;
  static const double doorHalf = 56;
  static const int maxFloor = 5;

  bool _ready = false;
  double _audioCooldown = 0;
  final Map<RoomNode, List<Pickup>> _roomPickups = {};
  final Map<RoomNode, List<Obstacle>> _roomObstacles = {};
  final Map<RoomNode, List<SecurityCamera>> _roomCameras = {};
  final Set<RoomNode> _portalRooms = {};

  Player _createPlayer() {
    final created = Player(agent);
    created.applyItem(itemById(agent.startingItem));
    created.hp = created.maxHp;
    return created;
  }

  // ------------------------------------------------------------------ 布局

  void resize(Size newSize) {
    if (newSize.width < 120 || newSize.height < 120) return;
    if (_ready &&
        (size.width - newSize.width).abs() < 1 &&
        (size.height - newSize.height).abs() < 1) {
      return;
    }
    size = newSize;
    field = Rect.fromLTWH(
      wall,
      wall,
      math.max(220, newSize.width - wall * 2),
      math.max(220, newSize.height - wall * 2),
    );
    if (!_ready) {
      _ready = true;
      _startFloor(1);
    } else {
      _clampAll();
    }
  }

  void _clampAll() {
    player.pos = _clampToField(player.pos, player.radius);
    for (final enemy in enemies) {
      enemy.pos = _clampToField(enemy.pos, enemy.radius);
    }
    boss?.pos = _clampToField(boss!.pos, boss!.radius);
    bullets.removeWhere((bullet) => !field.inflate(80).contains(bullet.pos));
  }

  Offset _clampToField(Offset position, double radius) => Offset(
    clampd(position.dx, field.left + radius, field.right - radius),
    clampd(position.dy, field.top + radius, field.bottom - radius),
  );

  Rect doorRect(RoomDir dir) {
    switch (dir) {
      case RoomDir.up:
        return Rect.fromLTWH(
          field.center.dx - doorHalf,
          field.top - wall,
          doorHalf * 2,
          wall * 2,
        );
      case RoomDir.down:
        return Rect.fromLTWH(
          field.center.dx - doorHalf,
          field.bottom - wall,
          doorHalf * 2,
          wall * 2,
        );
      case RoomDir.left:
        return Rect.fromLTWH(
          field.left - wall,
          field.center.dy - doorHalf,
          wall * 2,
          doorHalf * 2,
        );
      case RoomDir.right:
        return Rect.fromLTWH(
          field.right - wall,
          field.center.dy - doorHalf,
          wall * 2,
          doorHalf * 2,
        );
    }
  }

  bool get doorsLocked => room.isCombat && !room.cleared;

  String get difficultyName => difficulty.def.name;

  String get roomLabel => switch (room.type) {
    RoomType.start => '安全屋',
    RoomType.combat => '交战区',
    RoomType.shop => '补给站',
    RoomType.treasure => '宝箱房',
    RoomType.boss => 'BOSS',
  };

  // ------------------------------------------------------------------ 楼层

  void _startFloor(int number) {
    floor = number;
    map = generateFloor(floor, math.Random(seed + floor * 977));
    _roomPickups.clear();
    _roomObstacles.clear();
    _roomCameras.clear();
    _portalRooms.clear();
    enemies.clear();
    bullets.clear();
    pickups.clear();
    obstacles.clear();
    cameras.clear();
    particles.clear();
    floats.clear();
    shockwaves.clear();
    boss = null;
    room = map.start;
    room.visited = true;
    player.pos = field.center;
    player.shield = player.shieldPerRoom;
    _populateRoom();
    room.entered = true;
    _showBanner('第 $floor 层 · ${_floorName(floor)}', 2.0);
  }

  String _floorName(int value) => switch (value) {
    1 => '残响街区',
    2 => '镜像回廊',
    3 => '霓虹深渊',
    4 => '无声地铁',
    _ => '归零塔顶',
  };

  void _enterRoom(RoomNode next, RoomDir travel) {
    _roomPickups[room] = List<Pickup>.from(pickups);
    _roomObstacles[room] = List<Obstacle>.from(obstacles);
    _roomCameras[room] = List<SecurityCamera>.from(cameras);
    room = next;
    room.visited = true;
    enemies.clear();
    boss = null;
    bullets.clear();
    pickups.clear();
    obstacles.clear();
    cameras.clear();
    particles.clear();
    floats.clear();
    shockwaves.clear();
    player.pos = _entryPoint(travel);
    player.invuln = 0.7;
    if (!room.entered) {
      room.entered = true;
      _populateRoom();
    }
    pickups.addAll(_roomPickups[room] ?? const []);
    obstacles.addAll(_roomObstacles[room] ?? const []);
    cameras.addAll(_roomCameras[room] ?? const []);
    player.shield = math.max(player.shield, player.shieldPerRoom);
    if (room.isBoss && room.cleared) _spawnPortal();
    _showBanner(roomLabel, 1.0);
    if (room.isBoss && !room.cleared) {
      _showBanner('BOSS · ${boss?.spec.name ?? ''}', 2.2);
      shake = 16;
      flash = 0.45;
      _play('skill');
    }
    _play('click');
  }

  Offset _entryPoint(RoomDir travel) {
    final inset = wall + player.radius + 20;
    switch (travel) {
      case RoomDir.up:
        return Offset(field.center.dx, field.bottom - inset);
      case RoomDir.down:
        return Offset(field.center.dx, field.top + inset);
      case RoomDir.left:
        return Offset(field.right - inset, field.center.dy);
      case RoomDir.right:
        return Offset(field.left + inset, field.center.dy);
    }
  }

  void _goNextFloor() {
    if (floor >= maxFloor) {
      victory = true;
      _play('win');
      return;
    }
    player.heal(difficulty.def.healBetweenFloors);
    _startFloor(floor + 1);
    _play('skill');
  }

  // ------------------------------------------------------------------ 房间内容

  void _populateRoom() {
    final rng = math.Random(room.seed);
    switch (room.type) {
      case RoomType.start:
        room.cleared = true;
        _populateStart(rng);
        return;
      case RoomType.shop:
        room.cleared = true;
        _populateShop(rng);
        return;
      case RoomType.treasure:
        room.cleared = true;
        _populateTreasure(rng);
        return;
      case RoomType.boss:
        final spec = kBosses[math.min(floor, kBosses.length) - 1];
        final deepScale = 1 + (floor - 1) * 0.45;
        boss = Boss(
          spec,
          field.center,
          hpScale: difficulty.def.bossHp * deepScale,
        );
        return;
      case RoomType.combat:
        final config = difficulty.def;
        final count = 3 + floor + rng.nextInt(2) + config.extraEnemies;
        final eliteChance = math.min(
          0.55,
          config.eliteChance + (floor - 1) * 0.03,
        );
        final pool = _enemyPool(floor);
        for (var i = 0; i < count; i++) {
          final kind = pool[rng.nextInt(pool.length)];
          final elite = rng.nextDouble() < eliteChance;
          enemies.add(_makeEnemy(kind, _spawnPoint(rng), elite: elite));
        }
        _spawnObstacles(rng);
        _spawnCameras(rng);
        return;
    }
  }

  /// 起始房事件：黑市交易（花金币买道具）与急救站（免费回血）二选一。
  void _populateStart(math.Random rng) {
    final pool =
        kItems.where((item) => !player.items.contains(item.id)).toList()
          ..shuffle(rng);
    final baseY = field.center.dy + 30;
    if (pool.isNotEmpty) {
      pickups.add(
        Pickup(
          kind: PickupKind.event,
          item: pool.first,
          eventLabel: '黑市交易',
          cost: math.min(8, pool.first.cost),
          pos: Offset(field.center.dx - 78, baseY),
          pedestal: true,
        ),
      );
    }
    pickups.add(
      Pickup(
        kind: PickupKind.event,
        eventLabel: '急救站',
        pos: Offset(field.center.dx + 78, baseY),
        pedestal: true,
      ),
    );
  }

  Enemy _makeEnemy(
    EnemyKind kind,
    Offset spot, {
    bool small = false,
    bool elite = false,
  }) {
    final config = difficulty.def;
    final floorHp = 1 + (floor - 1) * 0.28;
    final floorSpeed = 1 + (floor - 1) * 0.035;
    return Enemy(
      kEnemySpecs[kind]!,
      spot,
      small: small,
      elite: elite,
      hpScale: config.enemyHp * floorHp,
      speedScale: config.enemySpeed * floorSpeed,
      modifier: _rollModifier(),
    );
  }

  /// 第 4 层起敌人有概率携带深层词条。
  EnemyModifier _rollModifier() {
    if (floor < 4) return EnemyModifier.none;
    final chance = floor >= 5 ? 0.65 : 0.45;
    if (_rng.nextDouble() >= chance) return EnemyModifier.none;
    const pool = [
      EnemyModifier.shielded,
      EnemyModifier.swift,
      EnemyModifier.volatile,
      EnemyModifier.regen,
    ];
    return pool[_rng.nextInt(pool.length)];
  }

  List<EnemyKind> _enemyPool(int value) => switch (value) {
    1 => [
      EnemyKind.chaser,
      EnemyKind.chaser,
      EnemyKind.chaser,
      EnemyKind.shooter,
      EnemyKind.charger,
      EnemyKind.orbiter,
    ],
    2 => [
      EnemyKind.chaser,
      EnemyKind.chaser,
      EnemyKind.shooter,
      EnemyKind.shooter,
      EnemyKind.charger,
      EnemyKind.exploder,
      EnemyKind.orbiter,
      EnemyKind.sniper,
      EnemyKind.bomber,
    ],
    _ => [
      EnemyKind.chaser,
      EnemyKind.shooter,
      EnemyKind.charger,
      EnemyKind.exploder,
      EnemyKind.splitter,
      EnemyKind.tank,
      EnemyKind.sniper,
      EnemyKind.orbiter,
      EnemyKind.healer,
      EnemyKind.bomber,
    ],
  };

  Offset _spawnPoint(math.Random rng) {
    for (var i = 0; i < 40; i++) {
      final point = Offset(
        field.left + 70 + rng.nextDouble() * (field.width - 140),
        field.top + 70 + rng.nextDouble() * (field.height - 140),
      );
      if ((point - player.pos).distance < 190) continue;
      if (obstacles.any(
        (obstacle) => circleHit(point, 28, obstacle.pos, obstacle.radius),
      )) {
        continue;
      }
      if (enemies.any((enemy) => (enemy.pos - point).distance < 48)) continue;
      return point;
    }
    return field.center;
  }

  void _spawnObstacles(math.Random rng) {
    final count = 1 + rng.nextInt(3);
    for (var i = 0; i < count; i++) {
      for (var attempt = 0; attempt < 24; attempt++) {
        final point = Offset(
          field.left + 90 + rng.nextDouble() * (field.width - 180),
          field.top + 90 + rng.nextDouble() * (field.height - 180),
        );
        if ((point - player.pos).distance < 160) continue;
        if ((point - field.center).distance < 90) continue;
        if (_nearDoor(point)) continue;
        if (enemies.any(
          (enemy) => (enemy.pos - point).distance < enemy.radius + 44,
        )) {
          continue;
        }
        if (obstacles.any(
          (other) => (other.pos - point).distance < other.radius + 60,
        )) {
          continue;
        }
        obstacles.add(Obstacle(point, 19 + rng.nextDouble() * 8));
        break;
      }
    }
  }

  void _spawnCameras(math.Random rng) {
    final count = 1 + (floor >= 3 ? 1 : 0);
    for (var i = 0; i < count; i++) {
      final side = rng.nextInt(4);
      final t = 0.24 + rng.nextDouble() * 0.52;
      late Offset pos;
      late double angle;
      switch (side) {
        case 0:
          pos = Offset(field.left + field.width * t, field.top + 20);
          angle = math.pi / 2;
          break;
        case 1:
          pos = Offset(field.left + field.width * t, field.bottom - 20);
          angle = -math.pi / 2;
          break;
        case 2:
          pos = Offset(field.left + 20, field.top + field.height * t);
          angle = 0;
          break;
        default:
          pos = Offset(field.right - 20, field.top + field.height * t);
          angle = math.pi;
          break;
      }
      if (_nearDoor(pos)) continue;
      cameras.add(SecurityCamera(pos, angle));
    }
  }

  bool _nearDoor(Offset point) {
    for (final door in RoomDir.values) {
      if ((point - doorRect(door).center).distance < 120) return true;
    }
    return false;
  }

  void _populateShop(math.Random rng) {
    final pool =
        kItems.where((item) => !player.items.contains(item.id)).toList()
          ..shuffle(rng);
    final baseY = field.center.dy - 50;
    for (var i = 0; i < 3 && i < pool.length; i++) {
      pickups.add(
        Pickup(
          kind: PickupKind.item,
          item: pool[i],
          cost: pool[i].cost,
          pos: Offset(field.center.dx + (i - 1) * 120, baseY),
          pedestal: true,
        ),
      );
    }
    pickups.add(
      Pickup(
        kind: PickupKind.heart,
        cost: 8,
        pos: Offset(field.center.dx, baseY + 150),
        pedestal: true,
      ),
    );
  }

  void _populateTreasure(math.Random rng) {
    final pool =
        kItems.where((item) => !player.items.contains(item.id)).toList()
          ..shuffle(rng);
    if (pool.isEmpty) return;
    pickups.add(
      Pickup(
        kind: PickupKind.item,
        item: pool.first,
        pos: field.center,
        pedestal: true,
      ),
    );
  }

  void _spawnPortal() {
    if (_portalRooms.contains(room)) return;
    _portalRooms.add(room);
    pickups.add(Pickup(kind: PickupKind.portal, pos: field.center));
  }

  // ------------------------------------------------------------------ 主循环

  void update(double delta, InputState input) {
    if (dead || victory) return;
    final dt = clampd(delta, 0, 0.05);
    time += dt;
    _audioCooldown = math.max(0, _audioCooldown - dt);
    shake = math.max(0, shake - dt * 46);
    flash = math.max(0, flash - dt * 3.4);
    if (bannerTimer > 0) {
      bannerTimer -= dt;
      if (bannerTimer <= 0) banner = null;
    }

    player.tick(dt);
    _updatePlayer(dt, input);
    _updateEnemies(dt);
    _updateCameras(dt);
    _updateBoss(dt);
    _updateBullets(dt);
    _updatePickups(dt);
    _updateParticles(dt);
    for (final wave in List<Shockwave>.of(shockwaves)) {
      wave.tick(dt);
      if (wave.life <= 0) shockwaves.remove(wave);
    }
    _resolveContacts();
    _checkRoomClear();
    _checkDoors();
    notifyListeners();
  }

  void _updatePlayer(double dt, InputState input) {
    final move = clampLength(input.move, 1);
    if (move != Offset.zero) {
      player.moveDir = move;
      player.walkPhase += dt * 11;
      player.pos = _moveWithCollision(
        player.pos,
        move * player.speedNow * dt,
        player.radius,
      );
      _dustTimer -= dt;
      if (_dustTimer <= 0) {
        _dustTimer = 0.15;
        particles.add(
          Particle(
            pos: player.pos + Offset(0, player.radius * 0.75),
            velocity: -move * 22 + Offset((_rng.nextDouble() - 0.5) * 24, -8),
            color: const Color(0x55FFFFFF),
            life: 0.24,
            size: 2.2,
          ),
        );
      }
    } else {
      player.moveDir = Offset.zero;
    }
    if (input.shooting) {
      player.aim = normalize(input.aim);
      if (player.fireTimer <= 0) _fire();
    }
  }

  void _fire() {
    player.fireTimer = player.fireIntervalNow;
    player.muzzle = 1;
    final count = player.bulletsNow;
    final spread = count > 1 ? 0.12 : 0.0;
    for (var i = 0; i < count; i++) {
      final angle = (i - (count - 1) / 2) * spread;
      final direction = rotateVector(player.aim, angle);
      final crit = _rng.nextDouble() < player.critNow;
      bullets.add(
        Bullet(
          pos: player.pos + direction * (player.radius + 8),
          velocity: direction * player.bulletSpeed,
          radius: player.bulletRadius,
          damage: player.damageNow * (crit ? 2 : 1),
          fromPlayer: true,
          pierce: player.pierceNow,
          crit: crit,
          color: crit ? AppColors.perfect : agent.accent,
        ),
      );
    }
    _play('shoot', gap: 0.07);
  }

  void _updateEnemies(double dt) {
    for (final enemy in List<Enemy>.of(enemies)) {
      enemy.tick(dt);
      if (enemy.modifier == EnemyModifier.regen &&
          enemy.alive &&
          enemy.hp < enemy.maxHp) {
        enemy.regenTimer -= dt;
        if (enemy.regenTimer <= 0) {
          enemy.regenTimer = 2.4;
          enemy.hp = math.min(enemy.maxHp, enemy.hp + enemy.maxHp * 0.06 + 1);
          _sparks(enemy.pos, const Color(0xFF69E08A), 3);
        }
      }
      final toPlayer = player.pos - enemy.pos;
      final distance = toPlayer.distance;
      final direction = normalize(toPlayer);

      switch (enemy.spec.kind) {
        case EnemyKind.chaser:
          enemy.pos = _moveWithCollision(
            enemy.pos,
            direction * enemy.speed * dt,
            enemy.radius,
          );
          break;
        case EnemyKind.shooter:
          enemy.fireTimer -= dt;
          if (distance > 260) {
            enemy.pos = _moveWithCollision(
              enemy.pos,
              direction * enemy.speed * dt,
              enemy.radius,
            );
          } else if (distance < 170) {
            enemy.pos = _moveWithCollision(
              enemy.pos,
              -direction * enemy.speed * 0.8 * dt,
              enemy.radius,
            );
          }
          if (enemy.fireTimer <= 0 && distance < 560) {
            enemy.fireTimer = 1.9;
            _enemyShot(
              enemy.pos,
              direction,
              speed: 250,
              color: enemy.spec.color,
            );
          }
          break;
        case EnemyKind.charger:
          if (enemy.dashing) {
            enemy.stateTimer -= dt;
            enemy.pos = _moveWithCollision(
              enemy.pos,
              enemy.dashDir * enemy.speed * 4.4 * dt,
              enemy.radius,
            );
            if (enemy.stateTimer <= 0) {
              enemy.dashing = false;
              enemy.actionTimer = 1.4;
            }
          } else if (enemy.winding) {
            enemy.stateTimer -= dt;
            if (enemy.stateTimer <= 0) {
              enemy.winding = false;
              enemy.dashing = true;
              enemy.stateTimer = 0.36;
              enemy.dashDir = direction;
            }
          } else {
            enemy.actionTimer -= dt;
            enemy.pos = _moveWithCollision(
              enemy.pos,
              direction * enemy.speed * 0.45 * dt,
              enemy.radius,
            );
            if (enemy.actionTimer <= 0) {
              enemy.winding = true;
              enemy.stateTimer = 0.62;
            }
          }
          break;
        case EnemyKind.exploder:
          enemy.pos = _moveWithCollision(
            enemy.pos,
            direction * enemy.speed * dt,
            enemy.radius,
          );
          if (distance < 46) {
            _explodeEnemy(enemy);
          }
          break;
        case EnemyKind.splitter:
        case EnemyKind.tank:
          enemy.pos = _moveWithCollision(
            enemy.pos,
            direction * enemy.speed * dt,
            enemy.radius,
          );
          break;
        case EnemyKind.sniper:
          enemy.fireTimer -= dt;
          if (distance > 320) {
            enemy.pos = _moveWithCollision(
              enemy.pos,
              direction * enemy.speed * dt,
              enemy.radius,
            );
          } else if (distance < 200) {
            enemy.pos = _moveWithCollision(
              enemy.pos,
              -direction * enemy.speed * 0.9 * dt,
              enemy.radius,
            );
          }
          if (enemy.winding) {
            enemy.dashDir = direction;
            enemy.stateTimer -= dt;
            if (enemy.stateTimer <= 0) {
              enemy.winding = false;
              _enemyShot(
                enemy.pos,
                enemy.dashDir,
                speed: 430,
                radius: 5,
                color: enemy.spec.color,
              );
              _play('shoot', gap: 0.1);
            }
          } else if (enemy.fireTimer <= 0 && distance < 620) {
            enemy.winding = true;
            enemy.stateTimer = 0.8;
            enemy.fireTimer = 3.0;
          }
          break;
        case EnemyKind.orbiter:
          enemy.orbitAngle += dt * 1.35;
          final orbitTarget =
              player.pos +
              Offset(math.cos(enemy.orbitAngle), math.sin(enemy.orbitAngle)) *
                  168;
          enemy.pos = _moveWithCollision(
            enemy.pos,
            normalize(orbitTarget - enemy.pos) * enemy.speed * 1.5 * dt,
            enemy.radius,
          );
          enemy.fireTimer -= dt;
          if (enemy.fireTimer <= 0 && distance < 640) {
            enemy.fireTimer = 2.2;
            _enemyShot(
              enemy.pos,
              direction,
              speed: 235,
              color: enemy.spec.color,
            );
          }
          break;
        case EnemyKind.healer:
          if (distance < 210) {
            enemy.pos = _moveWithCollision(
              enemy.pos,
              -direction * enemy.speed * dt,
              enemy.radius,
            );
          } else if (distance > 340) {
            enemy.pos = _moveWithCollision(
              enemy.pos,
              direction * enemy.speed * dt,
              enemy.radius,
            );
          }
          enemy.actionTimer -= dt;
          if (enemy.actionTimer <= 0) {
            enemy.actionTimer = 3.2;
            var healed = 0;
            for (final other in enemies) {
              if (identical(other, enemy) || !other.alive) continue;
              if (other.hp >= other.maxHp) continue;
              if ((other.pos - enemy.pos).distance > 140) continue;
              other.hp = math.min(other.maxHp, other.hp + other.maxHp * 0.22);
              healed += 1;
              _float(
                other.pos + Offset(0, -other.radius - 6),
                '修复',
                AppColors.good,
                size: 9,
              );
            }
            if (healed > 0) {
              enemy.pulse = 1;
              shockwaves.add(
                Shockwave(
                  pos: enemy.pos,
                  color: AppColors.good,
                  maxRadius: 140,
                  life: 0.5,
                  width: 3,
                ),
              );
              _play('heal', gap: 0.4);
            }
          }
          break;
        case EnemyKind.bomber:
          if (distance > 300) {
            enemy.pos = _moveWithCollision(
              enemy.pos,
              direction * enemy.speed * dt,
              enemy.radius,
            );
          } else if (distance < 155) {
            enemy.pos = _moveWithCollision(
              enemy.pos,
              -direction * enemy.speed * 0.85 * dt,
              enemy.radius,
            );
          }
          enemy.fireTimer -= dt;
          if (enemy.fireTimer <= 0 && distance < 660) {
            enemy.fireTimer = 3.0;
            final travel = player.pos - enemy.pos;
            final fuse = clampd(travel.distance / 170, 0.55, 1.5);
            bullets.add(
              Bullet(
                  pos: enemy.pos,
                  velocity: travel / fuse,
                  radius: 9,
                  damage: 0,
                  fromPlayer: false,
                  color: enemy.spec.color,
                )
                ..bomb = true
                ..fuse = fuse
                ..blastRadius = 62,
            );
            _play('skill', gap: 0.3);
          }
          break;
      }
    }
  }

  void _updateCameras(double dt) {
    if (cameras.isEmpty) return;
    for (final camera in cameras) {
      if (!camera.alive) continue;
      camera.cooldown = math.max(0, camera.cooldown - dt);
      camera.sweep += dt * camera.sweepDir * 0.9;
      if (camera.sweep > 0.7) {
        camera.sweep = 0.7;
        camera.sweepDir = -1;
      } else if (camera.sweep < -0.7) {
        camera.sweep = -0.7;
        camera.sweepDir = 1;
      }
      camera.angle = camera.baseAngle + math.sin(camera.sweep) * 0.55;
      if (camera.cooldown > 0) {
        camera.alert = 0;
        continue;
      }
      final toPlayer = player.pos - camera.pos;
      final distance = toPlayer.distance;
      var seen = false;
      if (distance > 1 && distance < 210) {
        final delta =
            (math.atan2(toPlayer.dy, toPlayer.dx) - camera.angle).abs() %
            (math.pi * 2);
        final angleToPlayer = delta > math.pi ? math.pi * 2 - delta : delta;
        seen = angleToPlayer < 0.42;
      }
      camera.alert = seen
          ? camera.alert + dt
          : math.max(0, camera.alert - dt * 1.6);
      if (camera.alert >= 1.1) _triggerAlarm(camera);
    }
  }

  void _triggerAlarm(SecurityCamera camera) {
    camera.alert = 0;
    camera.cooldown = 16;
    flash = 0.5;
    shake = math.max(shake, 10);
    _showBanner('警报 · 增援抵达', 1.6);
    _play('skill');
    final pool = _enemyPool(floor);
    for (var i = 0; i < 2; i++) {
      final kind = pool[_rng.nextInt(pool.length)];
      enemies.add(_makeEnemy(kind, _spawnPoint(_rng)));
    }
  }

  void _updateBoss(double dt) {
    final target = boss;
    if (target == null || !target.alive) return;
    target.tick(dt);
    if (target.phase > target.lastPhase) {
      target.lastPhase = target.phase;
      _showBanner(target.phase == 3 ? 'BOSS · 狂暴' : 'BOSS · 第二阶段', 1.1);
      flash = math.max(flash, 0.3);
      _play('skill');
    }
    final toPlayer = player.pos - target.pos;
    final direction = normalize(toPlayer);

    switch (target.spec.id) {
      case 'lowfreq':
        if (target.charging) {
          target.chargeTimer -= dt;
          if (target.chargeTimer <= 0) {
            target.charging = false;
            target.specialTimer = 7.5;
            shake = math.max(shake, 9);
            flash = math.max(flash, 0.3);
            shockwaves.add(
              Shockwave(
                pos: target.pos,
                color: target.spec.color,
                maxRadius: 300,
                life: 0.6,
                width: 6,
              ),
            );
            _ring(target.pos, 24, speed: 175);
            _play('explode');
          }
        } else {
          target.specialTimer -= dt;
          if (target.specialTimer <= 0) {
            target.charging = true;
            target.chargeTimer = 1.1;
            _float(
              target.pos + Offset(0, -target.radius - 10),
              '低频蓄力',
              target.spec.color,
              size: 11,
            );
            _play('skill');
          }
          final drift =
              direction * 26 +
              Offset(math.cos(time * 0.9) * 26, math.sin(time * 0.7) * 18);
          target.pos = _moveWithCollision(
            target.pos,
            drift * dt,
            target.radius,
          );
        }
        target.primaryTimer -= dt;
        if (target.primaryTimer <= 0) {
          _ring(
            target.pos,
            10 + target.phase * 3,
            speed: 205 + target.phase * 18,
          );
          target.primaryTimer = target.phase >= 2 ? 1.65 : 2.3;
        }
        if (target.phase >= 2) {
          target.secondaryTimer -= dt;
          if (target.secondaryTimer <= 0) {
            _fan(target.pos, direction, 3, 0.22, speed: 270);
            target.secondaryTimer = 1.5;
          }
        }
        break;
      case 'mirror':
        target.primaryTimer -= dt;
        if (target.primaryTimer <= 0) {
          _fan(
            target.pos,
            direction,
            target.phase >= 2 ? 5 : 3,
            0.2,
            speed: 255,
          );
          target.primaryTimer = 1.3;
        }
        target.reflectTimer = math.max(0, target.reflectTimer - dt);
        target.reflectCooldown = math.max(0, target.reflectCooldown - dt);
        if (target.reflectCooldown <= 0 && target.reflectTimer <= 0) {
          target.reflectTimer = 1.8;
          target.reflectCooldown = 6.5;
          _float(
            target.pos + Offset(0, -target.radius - 10),
            '镜面反射',
            target.spec.color,
            size: 11,
          );
          _play('good');
        }
        target.teleportTimer -= dt;
        if (target.teleportTimer <= 0) {
          _sparks(target.pos, target.spec.color, 16);
          target.pos = _teleportSpot();
          _sparks(target.pos, target.spec.color, 16);
          target.teleportTimer = 3.4;
        }
        if (!target.summoned66 && target.hpRatio < 0.66) {
          target.summoned66 = true;
          _summonMinions(target, 2);
        }
        if (!target.summoned33 && target.hpRatio < 0.33) {
          target.summoned33 = true;
          _summonMinions(target, 3);
        }
        break;
      case 'entropy':
        if (target.pullTimer > 0) {
          target.pullTimer = math.max(0, target.pullTimer - dt);
          final well = target.pullPos;
          if (well != null) {
            final toWell = well - player.pos;
            if (toWell.distance > 8) {
              player.pos = _moveWithCollision(
                player.pos,
                normalize(toWell) * 62 * dt,
                player.radius,
              );
            }
            if (target.pullTimer <= 0) {
              _ring(well, 18, speed: 170);
              shockwaves.add(
                Shockwave(
                  pos: well,
                  color: target.spec.color,
                  maxRadius: 120,
                  life: 0.45,
                  width: 5,
                ),
              );
              if ((player.pos - well).distance < 92) {
                _damagePlayer(2, from: well);
              }
              shake = math.max(shake, 9);
              flash = math.max(flash, 0.25);
              _play('explode');
              target.pullPos = null;
              target.specialTimer = 9;
            }
          }
        } else {
          target.specialTimer -= dt;
          if (target.specialTimer <= 0) {
            target.pullTimer = 2.2;
            target.pullPos = _clampToField(player.pos, 70);
            _float(target.pullPos!, '引力坍缩', target.spec.color, size: 11);
            _play('skill');
          }
        }
        if (target.dashing) {
          target.dashTimer -= dt;
          target.pos = _moveWithCollision(
            target.pos,
            target.dashDir * 560 * dt,
            target.radius,
          );
          if (target.dashTimer <= 0) {
            target.dashing = false;
            target.dashTimer = 4.2;
          }
        } else {
          target.pos = _moveWithCollision(
            target.pos,
            direction * 24 * dt,
            target.radius,
          );
          if (target.phase >= 2) {
            target.dashTimer -= dt;
            if (target.dashTimer <= 0) {
              target.dashing = true;
              target.dashDir = direction;
              target.dashTimer = 0.42;
            }
          }
        }
        target.spiralAngle += dt * (target.phase >= 2 ? 3.6 : 2.2);
        target.primaryTimer -= dt;
        if (target.primaryTimer <= 0) {
          final angle = target.spiralAngle;
          _enemyShot(
            target.pos,
            Offset(math.cos(angle), math.sin(angle)),
            speed: 200,
            color: target.spec.color,
          );
          target.primaryTimer = target.phase >= 3 ? 0.075 : 0.13;
        }
        if (target.phase >= 2) {
          target.secondaryTimer -= dt;
          if (target.secondaryTimer <= 0) {
            _ring(target.pos, 16, speed: 190);
            target.secondaryTimer = 2.5;
          }
        }
        break;
      case 'ironveil':
        target.pos = _moveWithCollision(
          target.pos,
          direction * 20 * dt,
          target.radius,
        );
        target.primaryTimer -= dt;
        if (target.primaryTimer <= 0) {
          _fan(
            target.pos,
            direction,
            target.phase >= 2 ? 5 : 3,
            0.17,
            speed: 265,
          );
          target.primaryTimer = target.phase >= 2 ? 1.25 : 1.7;
        }
        target.secondaryTimer -= dt;
        if (target.secondaryTimer <= 0) {
          for (var i = 0; i < 2; i++) {
            final spot = _clampToField(
              player.pos + Offset((i == 0 ? -1 : 1) * 44, 0),
              20,
            );
            bullets.add(
              Bullet(
                  pos: spot,
                  velocity: Offset.zero,
                  radius: 10,
                  damage: 0,
                  fromPlayer: false,
                  color: target.spec.color,
                )
                ..bomb = true
                ..fuse = 1.4
                ..blastRadius = 66,
            );
          }
          target.secondaryTimer = 4.2;
          _float(
            target.pos + Offset(0, -target.radius - 10),
            '布雷',
            target.spec.color,
            size: 11,
          );
          _play('skill');
        }
        if (target.phase >= 3) {
          target.specialTimer -= dt;
          if (target.specialTimer <= 0) {
            _ring(target.pos, 18, speed: 195);
            target.specialTimer = 5.5;
          }
        }
        break;
      case 'mother':
        target.pos = _moveWithCollision(
          target.pos,
          Offset(math.cos(time * 0.55) * 34, math.sin(time * 0.45) * 26) * dt,
          target.radius,
        );
        target.spiralAngle += dt * (target.phase >= 2 ? 4.4 : 3.0);
        target.primaryTimer -= dt;
        if (target.primaryTimer <= 0) {
          for (var arm = 0; arm < 2; arm++) {
            final angle = target.spiralAngle + arm * math.pi;
            _enemyShot(
              target.pos,
              Offset(math.cos(angle), math.sin(angle)),
              speed: 240,
              color: target.spec.color,
            );
          }
          target.primaryTimer = target.phase >= 3 ? 0.09 : 0.17;
        }
        target.secondaryTimer -= dt;
        if (target.secondaryTimer <= 0) {
          for (var i = 0; i < 2; i++) {
            enemies.add(
              _makeEnemy(EnemyKind.orbiter, _spawnPoint(_rng), small: true),
            );
          }
          target.secondaryTimer = 8;
          _float(
            target.pos + Offset(0, -target.radius - 10),
            '回声召唤',
            target.spec.color,
            size: 11,
          );
          _play('skill');
        }
        if (target.phase >= 3) {
          target.specialTimer -= dt;
          if (target.specialTimer <= 0) {
            _ring(target.pos, 20, speed: 205);
            target.specialTimer = 6;
          }
        }
        break;
    }
  }

  Offset _teleportSpot() {
    for (var i = 0; i < 24; i++) {
      final point = Offset(
        field.left + 120 + _rng.nextDouble() * (field.width - 240),
        field.top + 120 + _rng.nextDouble() * (field.height - 240),
      );
      if ((point - player.pos).distance > 220) return point;
    }
    return field.topCenter + const Offset(0, 160);
  }

  void _summonMinions(Boss owner, int count) {
    for (var i = 0; i < count; i++) {
      final angle = kTwoPi * i / count + _rng.nextDouble();
      final spot = _clampToField(
        owner.pos + Offset(math.cos(angle), math.sin(angle)) * 90,
        20,
      );
      enemies.add(_makeEnemy(EnemyKind.shooter, spot));
    }
    owner.summonFlash = 1;
    _play('skill');
  }

  void _ring(Offset origin, int count, {double speed = 220}) {
    for (var i = 0; i < count; i++) {
      final angle = kTwoPi * i / count + time * 0.4;
      _enemyShot(
        origin,
        Offset(math.cos(angle), math.sin(angle)),
        speed: speed,
        color: boss?.spec.color,
      );
    }
    _play('skill', gap: 0.35);
  }

  void _fan(
    Offset origin,
    Offset direction,
    int count,
    double spread, {
    double speed = 250,
  }) {
    for (var i = 0; i < count; i++) {
      final angle = (i - (count - 1) / 2) * spread;
      _enemyShot(
        origin,
        rotateVector(direction, angle),
        speed: speed,
        color: boss?.spec.color,
      );
    }
  }

  void _enemyShot(
    Offset from,
    Offset direction, {
    double speed = 250,
    double damage = 2,
    double radius = 6,
    Color? color,
  }) {
    bullets.add(
      Bullet(
        pos: from + direction * 12,
        velocity: direction * speed,
        radius: radius,
        damage: damage,
        fromPlayer: false,
        color: color ?? AppColors.magenta,
      ),
    );
  }

  void _updateBullets(double dt) {
    for (final bullet in List<Bullet>.of(bullets)) {
      bullet.tick(dt);
      if (bullet.life <= 0 || !field.inflate(40).contains(bullet.pos)) {
        bullets.remove(bullet);
        continue;
      }
      if (bullet.bomb) {
        bullet.fuse -= dt;
        if (bullet.fuse <= 0) {
          _bombBlast(bullet);
          bullets.remove(bullet);
        }
        continue;
      }
      var blocked = false;
      for (final obstacle in obstacles) {
        if (circleHit(
          bullet.pos,
          bullet.radius,
          obstacle.pos,
          obstacle.radius,
        )) {
          blocked = true;
          break;
        }
      }
      if (blocked) {
        _sparks(bullet.pos, bullet.color, 2);
        bullets.remove(bullet);
        continue;
      }

      if (bullet.fromPlayer) {
        SecurityCamera? hitCamera;
        for (final camera in cameras) {
          if (!camera.alive) continue;
          if (circleHit(bullet.pos, bullet.radius, camera.pos, 16)) {
            hitCamera = camera;
            break;
          }
        }
        if (hitCamera != null) {
          hitCamera.hp -= bullet.damage;
          _sparks(bullet.pos, AppColors.sp, 3);
          if (!hitCamera.alive) {
            _sparks(hitCamera.pos, AppColors.sp, 12);
            _float(hitCamera.pos, '监控已摧毁', AppColors.good);
            _play('explode', gap: 0.1);
            shake = math.max(shake, 4);
          }
          if (bullet.pierce > 0) {
            bullet.pierce -= 1;
          } else {
            bullets.remove(bullet);
          }
          continue;
        }

        Enemy? hitEnemy;
        for (final enemy in enemies) {
          if (bullet.hitIds.contains(enemy.id)) continue;
          if (circleHit(bullet.pos, bullet.radius, enemy.pos, enemy.radius)) {
            hitEnemy = enemy;
            break;
          }
        }
        if (hitEnemy != null) {
          bullet.hitIds.add(hitEnemy.id);
          _damageEnemy(
            hitEnemy,
            bullet.damage,
            crit: bullet.crit,
            push: normalize(bullet.velocity),
          );
          if (bullet.pierce > 0) {
            bullet.pierce -= 1;
          } else {
            bullets.remove(bullet);
          }
          continue;
        }
        final currentBoss = boss;
        if (currentBoss != null &&
            currentBoss.alive &&
            !bullet.hitIds.contains(-1) &&
            circleHit(
              bullet.pos,
              bullet.radius,
              currentBoss.pos,
              currentBoss.radius,
            )) {
          if (currentBoss.reflectTimer > 0) {
            bullet.fromPlayer = false;
            bullet.velocity = -bullet.velocity * 1.15;
            bullet.damage *= 0.35;
            bullet.color = currentBoss.spec.color;
            bullet.pierce = 0;
            _sparks(bullet.pos, currentBoss.spec.color, 4);
            continue;
          }
          bullet.hitIds.add(-1);
          _damageBoss(currentBoss, bullet.damage, crit: bullet.crit);
          if (bullet.pierce > 0) {
            bullet.pierce -= 1;
          } else {
            bullets.remove(bullet);
          }
        }
      } else {
        if (player.invuln <= 0 &&
            circleHit(bullet.pos, bullet.radius, player.pos, player.radius)) {
          _damagePlayer(bullet.damage, from: bullet.pos);
          bullets.remove(bullet);
        }
      }
    }
  }

  void _updatePickups(double dt) {
    final startFloor = floor;
    for (final pickup in List<Pickup>.of(pickups)) {
      if (floor != startFloor) return;
      pickup.bob += dt * 4;
      if (pickup.gone) {
        pickups.remove(pickup);
        continue;
      }
      final toPlayer = player.pos - pickup.pos;
      final distance = toPlayer.distance;
      final magnet =
          pickup.kind == PickupKind.coin ||
          (pickup.kind == PickupKind.heart && pickup.cost == 0);
      if (magnet && distance < player.pickupRange) {
        pickup.pos += normalize(toPlayer) * (360 * dt);
      }
      final reach = pickup.pedestal ? 46.0 : player.radius + 14;
      if (distance < reach) {
        _collectPickup(pickup);
      } else if (distance > 84) {
        pickup.denied = false;
      }
    }
  }

  void _collectPickup(Pickup pickup) {
    switch (pickup.kind) {
      case PickupKind.coin:
        coins += 1;
        pickup.gone = true;
        _sparks(pickup.pos, AppColors.gold, 3);
        _play('coin', gap: 0.05);
        break;
      case PickupKind.heart:
        if (pickup.cost > 0) {
          if (player.hp >= player.maxHp) {
            _deny(pickup, '生命已满');
            return;
          }
          if (coins < pickup.cost) {
            _deny(pickup, '金币不足');
            return;
          }
          coins -= pickup.cost;
        }
        player.heal(2);
        _float(player.pos, '+1 ♥', AppColors.hp);
        _play('heal');
        pickup.gone = true;
        break;
      case PickupKind.item:
        if (pickup.cost > 0) {
          if (coins < pickup.cost) {
            _deny(pickup, '金币不足');
            return;
          }
          coins -= pickup.cost;
        }
        final item = pickup.item!;
        player.applyItem(item);
        _float(player.pos, item.name, item.color);
        _play('pickup');
        pickup.gone = true;
        break;
      case PickupKind.echo:
        pickup.gone = true;
        _absorbEcho(pickup);
        break;
      case PickupKind.event:
        final item = pickup.item;
        if (item != null && pickup.cost > 0) {
          if (coins < pickup.cost) {
            _deny(pickup, '金币不足');
            return;
          }
          coins -= pickup.cost;
        }
        if (item != null) {
          player.applyItem(item);
          _float(player.pos, item.name, item.color);
        } else {
          player.heal(3);
          _float(player.pos, '+1.5 ♥', AppColors.hp);
        }
        pickup.gone = true;
        pickups.removeWhere(
          (other) => other.kind == PickupKind.event && other != pickup,
        );
        _play('pickup');
        break;
      case PickupKind.portal:
        pickup.gone = true;
        _goNextFloor();
        return;
    }
  }

  void _absorbEcho(Pickup pickup) {
    final kind = pickup.echoKind;
    if (kind == null) return;
    if (player.echoes.length >= 2) {
      player.echoes.clear();
      _resonanceBurst();
    }
    player.applyEcho(kind);
    final spec = kEnemySpecs[kind]!;
    _float(player.pos, '回响 · ${spec.name}', spec.color);
    _sparks(pickup.pos, spec.color, 10);
    shockwaves.add(
      Shockwave(
        pos: player.pos,
        color: spec.color,
        maxRadius: 52,
        life: 0.34,
        width: 3,
      ),
    );
    _play('pickup');
  }

  /// 爆裂词条：死亡时在原地留下一次小型爆炸。
  void _volatileBlast(Offset pos) {
    shockwaves.add(
      Shockwave(
        pos: pos,
        color: const Color(0xFFFF7043),
        maxRadius: 92,
        life: 0.45,
        width: 5,
      ),
    );
    _sparks(pos, const Color(0xFFFF7043), 12);
    if ((player.pos - pos).distance < 96) {
      _damagePlayer(1, from: pos);
    }
    shake = math.max(shake, 3);
    _play('explode', gap: 0.15);
  }

  /// 回响槽满时吸收新回响，转化为一次范围爆发。
  void _resonanceBurst() {
    bullets.removeWhere(
      (bullet) =>
          !bullet.fromPlayer && (bullet.pos - player.pos).distance < 170,
    );
    for (final enemy in List<Enemy>.of(enemies)) {
      if ((enemy.pos - player.pos).distance < 170) {
        _damageEnemy(enemy, 12);
      }
    }
    final currentBoss = boss;
    if (currentBoss != null &&
        currentBoss.alive &&
        (currentBoss.pos - player.pos).distance < 190) {
      _damageBoss(currentBoss, 20);
    }
    player.heal(1);
    shockwaves.add(
      Shockwave(
        pos: player.pos,
        color: AppColors.magenta,
        maxRadius: 170,
        life: 0.5,
        width: 6,
      ),
    );
    shake = math.max(shake, 10);
    flash = math.max(flash, 0.45);
    _showBanner('共鸣爆发', 1.2);
    _play('explode');
  }

  void _deny(Pickup pickup, String message) {
    if (pickup.denied) return;
    pickup.denied = true;
    _float(pickup.pos, message, AppColors.magenta);
    _play('miss');
  }

  void _updateParticles(double dt) {
    for (final particle in List<Particle>.of(particles)) {
      particle.tick(dt);
      if (particle.life <= 0) particles.remove(particle);
    }
    for (final text in List<FloatText>.of(floats)) {
      text.tick(dt);
      if (text.life <= 0) floats.remove(text);
    }
  }

  void _resolveContacts() {
    for (final enemy in List<Enemy>.of(enemies)) {
      if (!enemy.alive) continue;
      if (circleHit(player.pos, player.radius, enemy.pos, enemy.radius)) {
        if (player.thorns > 0) _damageEnemy(enemy, player.thorns);
        _damagePlayer(enemy.contactDamage, from: enemy.pos);
      }
    }
    final currentBoss = boss;
    if (currentBoss != null &&
        currentBoss.alive &&
        circleHit(
          player.pos,
          player.radius,
          currentBoss.pos,
          currentBoss.radius,
        )) {
      _damagePlayer(currentBoss.spec.contactDamage, from: currentBoss.pos);
    }
  }

  void _checkRoomClear() {
    if (room.cleared) return;
    if (!room.isCombat) return;
    if (enemies.isNotEmpty || (boss != null && boss!.alive)) return;
    if (room.type == RoomType.boss) return;
    room.cleared = true;
    roomsCleared += 1;
    _showBanner('房间清空', 1.0);
    _play('good');
  }

  void _checkDoors() {
    if (doorsLocked) return;
    for (final dir in RoomDir.values) {
      final next = room.linked(dir);
      if (next == null) continue;
      if (doorRect(dir).contains(player.pos)) {
        _enterRoom(next, dir);
        return;
      }
    }
  }

  // ------------------------------------------------------------------ 伤害

  void _damageEnemy(
    Enemy enemy,
    double amount, {
    bool crit = false,
    Offset? push,
  }) {
    if (!enemy.alive) return;
    final incoming = amount;
    if (enemy.shield > 0) {
      final absorbed = math.min(enemy.shield, amount);
      enemy.shield -= absorbed;
      amount -= absorbed;
      _sparks(enemy.pos, const Color(0xFF64D8FF), 3);
      if (enemy.shield <= 0) {
        shockwaves.add(
          Shockwave(
            pos: enemy.pos,
            color: const Color(0xFF64D8FF),
            maxRadius: enemy.radius + 26,
            life: 0.32,
            width: 3,
          ),
        );
      }
    }
    enemy.hp -= amount;
    enemy.hitFlash = 1;
    damageDealt += incoming;
    _sparks(enemy.pos, enemy.spec.color, crit ? 6 : 3);
    _float(
      enemy.pos + Offset(0, -enemy.radius - 4),
      '${incoming.round()}',
      crit ? AppColors.perfect : const Color(0xFFEDE7F6),
      size: crit ? 18 : 10,
    );
    if (crit) shake = math.max(shake, 2.5);
    if (push != null &&
        enemy.alive &&
        enemy.spec.kind != EnemyKind.tank &&
        enemy.spec.kind != EnemyKind.shooter) {
      enemy.pos = _moveWithCollision(
        enemy.pos,
        push * (enemy.small ? 11 : 7),
        enemy.radius,
      );
    }
    if (enemy.hp <= 0) _killEnemy(enemy);
  }

  void _killEnemy(Enemy enemy) {
    if (enemies.remove(enemy)) {
      kills += 1;
      if (enemy.modifier == EnemyModifier.volatile) {
        _volatileBlast(enemy.pos);
      }
      if (agent.id == 'gale') {
        player.killStacks = math.min(20, player.killStacks + 1);
      }
      if (player.lifesteal > 0) {
        player.heal(player.lifesteal);
        _float(
          enemy.pos,
          '+${player.lifesteal.toStringAsFixed(1)}',
          AppColors.hp,
        );
      }
      if (player.gainOverload((enemy.elite ? 18 : 10) * player.overloadGain)) {
        _showBanner('异能超载', 1.2);
        flash = math.max(flash, 0.5);
        shake = math.max(shake, 8);
        _play('skill');
      }
      if (enemy.elite) {
        _dropCoins(enemy.pos, 4 + _rng.nextInt(3));
        if (_rng.nextDouble() < 0.22) {
          pickups.add(Pickup(kind: PickupKind.heart, pos: enemy.pos));
        }
      } else {
        _dropCoins(enemy.pos, 1 + _rng.nextInt(2));
        if (_rng.nextDouble() < 0.05) {
          pickups.add(Pickup(kind: PickupKind.heart, pos: enemy.pos));
        }
      }
      if (!enemy.small && (enemy.elite || _rng.nextDouble() < 0.15)) {
        pickups.add(
          Pickup(
            kind: PickupKind.echo,
            pos: _clampToField(enemy.pos + const Offset(0, 8), 12),
            echoKind: enemy.spec.kind,
          ),
        );
      }
      if (enemy.spec.kind == EnemyKind.splitter && !enemy.small) {
        for (final dir in [-1.0, 1.0]) {
          enemies.add(
            _makeEnemy(
              EnemyKind.splitter,
              _clampToField(enemy.pos + Offset(dir * 20, 0), 12),
              small: true,
            ),
          );
        }
      }
      if (enemy.spec.kind == EnemyKind.exploder) {
        _explode(enemy.pos, enemy.radius);
      }
      _sparks(enemy.pos, enemy.spec.color, 10);
      shockwaves.add(
        Shockwave(
          pos: enemy.pos,
          color: enemy.spec.color,
          maxRadius: enemy.radius * 2.6,
          life: 0.32,
          width: 2.5,
        ),
      );
      shake = math.max(shake, 4);
      _play('hit_heavy', gap: 0.09);
    }
  }

  void _explodeEnemy(Enemy enemy) {
    if (enemies.remove(enemy)) {
      kills += 1;
      _explode(enemy.pos, 74);
      _sparks(enemy.pos, enemy.spec.color, 14);
      _play('explode', gap: 0.15);
      _dropCoins(enemy.pos, 1);
    }
  }

  void _explode(Offset position, double radius) {
    _sparks(position, const Color(0xFF9BE36B), 14);
    shockwaves.add(
      Shockwave(
        pos: position,
        color: const Color(0xFF9BE36B),
        maxRadius: radius,
        life: 0.45,
        width: 5,
      ),
    );
    shake = math.max(shake, 7);
    if ((player.pos - position).distance < radius + player.radius) {
      _damagePlayer(2, from: position);
    }
  }

  void _bombBlast(Bullet bullet) {
    shockwaves
      ..add(
        Shockwave(
          pos: bullet.pos,
          color: bullet.color,
          maxRadius: bullet.blastRadius,
          life: 0.5,
          width: 6,
        ),
      )
      ..add(
        Shockwave(
          pos: bullet.pos,
          color: const Color(0xAAFFFFFF),
          maxRadius: bullet.blastRadius * 0.6,
          life: 0.3,
          width: 3,
        ),
      );
    _sparks(bullet.pos, bullet.color, 18);
    shake = math.max(shake, 7);
    flash = math.max(flash, 0.25);
    _play('explode', gap: 0.12);
    if ((player.pos - bullet.pos).distance <
        bullet.blastRadius + player.radius) {
      _damagePlayer(2, from: bullet.pos);
    }
  }

  void _damageBoss(Boss target, double amount, {bool crit = false}) {
    target.hp -= amount;
    target.hitFlash = 1;
    damageDealt += amount;
    _sparks(target.pos, target.spec.color, crit ? 6 : 3);
    _float(
      target.pos + Offset((_rng.nextDouble() - 0.5) * 44, -target.radius * 0.5),
      '${amount.round()}',
      crit ? AppColors.perfect : const Color(0xFFEDE7F6),
      size: crit ? 22 : 13,
    );
    if (crit) shake = math.max(shake, 3);
    if (target.hp <= 0) _defeatBoss(target);
  }

  void _defeatBoss(Boss target) {
    target.hp = 0;
    boss = null;
    kills += 1;
    _sparks(target.pos, target.spec.color, 40);
    shockwaves
      ..add(
        Shockwave(
          pos: target.pos,
          color: target.spec.color,
          maxRadius: 240,
          life: 0.9,
          width: 7,
        ),
      )
      ..add(
        Shockwave(
          pos: target.pos,
          color: const Color(0xCCFFFFFF),
          maxRadius: 150,
          life: 0.6,
          width: 3,
        ),
      );
    shake = 20;
    flash = 0.9;
    room.cleared = true;
    roomsCleared += 1;
    _dropCoins(target.pos, 12);
    pickups.add(Pickup(kind: PickupKind.heart, pos: target.pos));
    _spawnPortal();
    _showBanner('${target.spec.name} 已被击破', 2.0);
    _play('win');
  }

  void _damagePlayer(double amount, {Offset? from}) {
    if (dead || player.invuln > 0) return;
    if (player.shield > 0) {
      player.shield -= 1;
      player.invuln = 0.6;
      _float(player.pos, '护盾抵挡', AppColors.sp);
      shockwaves.add(
        Shockwave(
          pos: player.pos,
          color: AppColors.sp,
          maxRadius: 48,
          life: 0.38,
          width: 4,
        ),
      );
      _play('good');
      return;
    }
    player.hp -= amount * difficulty.def.enemyDamage * (1 + (floor - 1) * 0.1);
    hitsTaken += 1;
    player.invuln = 0.95;
    player.hitFlash = 1;
    shake = math.max(shake, 12);
    flash = 0.55;
    _sparks(player.pos, AppColors.hp, 9);
    shockwaves.add(
      Shockwave(
        pos: player.pos,
        color: AppColors.hp,
        maxRadius: 54,
        life: 0.42,
        width: 4,
      ),
    );
    _play('hit');
    if (from != null) {
      player.pos = _moveWithCollision(
        player.pos,
        normalize(player.pos - from) * 24,
        player.radius,
      );
    }
    if (player.hp <= 0) {
      player.hp = 0;
      _die();
    }
  }

  void _die() {
    dead = true;
    banner = null;
    _play('lose');
  }

  void _dropCoins(Offset position, int count) {
    for (var i = 0; i < count; i++) {
      final jitter = randomUnit(_rng) * (6 + _rng.nextDouble() * 20);
      pickups.add(Pickup(kind: PickupKind.coin, pos: position + jitter));
    }
  }

  void _sparks(Offset position, Color color, int count) {
    for (var i = 0; i < count; i++) {
      particles.add(
        Particle(
          pos: position,
          velocity: randomUnit(_rng) * (40 + _rng.nextDouble() * 130),
          color: color,
          life: 0.22 + _rng.nextDouble() * 0.34,
          size: 1.4 + _rng.nextDouble() * 2.2,
        ),
      );
    }
  }

  void _float(Offset position, String text, Color color, {double size = 12}) {
    if (floats.length > 28) floats.removeAt(0);
    floats.add(FloatText(position, text, color, size: size));
  }

  void _showBanner(String text, double duration) {
    banner = text;
    bannerTimer = duration;
  }

  void _play(String name, {double gap = 0}) {
    if (gap > 0) {
      if (_audioCooldown > 0) return;
      _audioCooldown = gap;
    }
    audio.play(name);
  }

  // ------------------------------------------------------------------ 碰撞

  Offset _moveWithCollision(Offset position, Offset delta, double radius) {
    var result = position;
    result = _resolve(result + Offset(delta.dx, 0), radius);
    result = _resolve(result + Offset(0, delta.dy), radius);
    return result;
  }

  Offset _resolve(Offset position, double radius) {
    var result = Offset(
      clampd(position.dx, field.left + radius, field.right - radius),
      clampd(position.dy, field.top + radius, field.bottom - radius),
    );
    for (final obstacle in obstacles) {
      final distance = (result - obstacle.pos).distance;
      final minDistance = obstacle.radius + radius;
      if (distance < minDistance && distance > 0.0001) {
        result =
            obstacle.pos +
            normalize(result - obstacle.pos) * (minDistance + 0.1);
      }
    }
    return Offset(
      clampd(result.dx, field.left + radius, field.right - radius),
      clampd(result.dy, field.top + radius, field.bottom - radius),
    );
  }

  // ------------------------------------------------------------------ 结算

  @visibleForTesting
  void enterRoomForTest(RoomNode next) => _enterRoom(next, RoomDir.up);

  @visibleForTesting
  void defeatBossForTest() {
    final target = boss;
    if (target != null) _defeatBoss(target);
  }

  RunResult buildResult() => RunResult(
    agent: agent,
    difficulty: difficulty,
    win: victory,
    floorReached: floor,
    roomsCleared: roomsCleared,
    kills: kills,
    coins: coins,
    seconds: time,
    hitsTaken: hitsTaken,
    items: player.items.map(itemById).toList(),
  );
}
