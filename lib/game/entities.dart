import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'agent_defs.dart';
import 'enemy_defs.dart';
import 'item_defs.dart';
import 'math_utils.dart';

class Player {
  Player(this.agent)
    : pos = const Offset(0, 0),
      aim = const Offset(1, 0),
      hp = agent.maxHp,
      maxHp = agent.maxHp,
      speed = agent.speed,
      damage = agent.damage,
      fireInterval = agent.fireInterval,
      bulletSpeed = agent.bulletSpeed,
      bulletRadius = agent.bulletRadius,
      bullets = agent.bullets,
      pierce = agent.pierce,
      critChance = agent.critChance,
      shield = agent.id == 'bulwark' ? 1 : 0 {
    if (agent.id == 'bulwark') shieldPerRoom = 1;
    if (agent.id == 'aoi') lifesteal = 0.5;
  }

  final AgentDef agent;
  Offset pos;
  Offset aim;
  double hp;
  double maxHp;
  double speed;
  double damage;
  double fireInterval;
  double bulletSpeed;
  double bulletRadius;
  double critChance;
  double lifesteal = 0;
  double pickupRange = 34;
  double lowHpBonus = 0;
  double thorns = 0;
  double overloadGain = 1;
  int bullets;
  int pierce;
  double shield = 0;
  double shieldPerRoom = 0;
  int killStacks = 0;
  final List<String> items = [];

  /// 已吸收的回响（最多 2 个）。
  final List<EnemyKind> echoes = [];

  /// 异能超载能量（0-100）与持续时间。
  double overload = 0;
  bool overloadActive = false;
  double overloadTimer = 0;
  static const double overloadDuration = 6;

  double fireTimer = 0;
  double invuln = 0;
  double hitFlash = 0;
  double muzzle = 0;
  Offset moveDir = Offset.zero;
  double walkPhase = 0;

  double get hpRatio => maxHp <= 0 ? 0 : (hp / maxHp).clamp(0.0, 1.0);
  double get radius => 13;
  bool get alive => hp > 0;

  double get damageNow {
    var value = damage * (1 + (hpRatio <= 0.3 ? lowHpBonus : 0));
    if (overloadActive) {
      value *= 1.55;
      if (agent.id == 'bulwark') value += 0.8;
    }
    return value;
  }

  double get fireIntervalNow {
    var value = fireInterval * (1 - math.min(0.4, killStacks * 0.02));
    if (overloadActive) value *= 0.6;
    return clampd(value, 0.05, 2);
  }

  double get speedNow =>
      speed + (overloadActive ? (agent.id == 'gale' ? 46 : 28) : 0);

  int get bulletsNow =>
      bullets + (overloadActive ? (agent.id == 'echo' ? 2 : 1) : 0);

  int get pierceNow => pierce + (overloadActive && agent.id == 'ren' ? 2 : 0);

  double get critNow => clampd(
    critChance + (overloadActive && agent.id == 'aoi' ? 0.25 : 0),
    0,
    0.95,
  );

  /// 吸收一个回响，立即获得小幅永久强化。
  void applyEcho(EnemyKind kind) {
    echoes.add(kind);
    switch (kind) {
      case EnemyKind.chaser:
        speed += 6;
        break;
      case EnemyKind.shooter:
        damage += 0.3;
        break;
      case EnemyKind.charger:
        bulletSpeed += 20;
        break;
      case EnemyKind.exploder:
        bulletRadius += 0.8;
        break;
      case EnemyKind.splitter:
        critChance = clampd(critChance + 0.03, 0, 0.85);
        break;
      case EnemyKind.tank:
        maxHp += 1;
        hp = math.min(maxHp, hp + 1);
        break;
      case EnemyKind.sniper:
        bulletSpeed += 30;
        break;
      case EnemyKind.orbiter:
        fireInterval = clampd(fireInterval * 0.95, 0.05, 2);
        break;
      case EnemyKind.healer:
        lifesteal += 0.2;
        break;
      case EnemyKind.bomber:
        bulletRadius += 1;
        break;
    }
  }

  /// 返回 true 表示本次充能触发了超载。
  bool gainOverload(double amount) {
    if (overloadActive) return false;
    overload = clampd(overload + amount, 0, 100);
    if (overload < 100) return false;
    overloadActive = true;
    overloadTimer = overloadDuration;
    overload = 100;
    return true;
  }

  void applyItem(ItemDef item) {
    final mods = item.mods;
    damage += mods.damage;
    fireInterval = clampd(fireInterval * mods.fireIntervalMul, 0.06, 2);
    speed += mods.speed;
    bulletSpeed += mods.bulletSpeed;
    bulletRadius += mods.bulletRadius;
    bullets += mods.bullets;
    pierce += mods.pierce;
    lifesteal += mods.lifesteal;
    critChance = clampd(critChance + mods.critChance, 0, 0.85);
    pickupRange += mods.pickupRange;
    lowHpBonus += mods.lowHpBonus;
    thorns += mods.thorns;
    overloadGain += mods.overloadGain;
    shieldPerRoom += mods.shieldPerRoom;
    maxHp += mods.maxHp;
    hp = math.min(maxHp, hp + mods.maxHp + mods.heal);
    items.add(item.id);
  }

  void heal(double amount) {
    hp = math.min(maxHp, hp + amount);
  }

  void tick(double dt) {
    fireTimer -= dt;
    invuln = math.max(0, invuln - dt);
    hitFlash = math.max(0, hitFlash - dt * 5);
    muzzle = math.max(0, muzzle - dt * 6);
    if (overloadActive) {
      overloadTimer = math.max(0, overloadTimer - dt);
      overload = overloadTimer / overloadDuration * 100;
      if (overloadTimer <= 0) {
        overloadActive = false;
        overload = 0;
      }
    }
  }
}

enum EnemyModifier { none, shielded, swift, volatile, regen }

class Enemy {
  Enemy(
    EnemySpec spec,
    this.pos, {
    bool small = false,
    bool elite = false,
    double hpScale = 1,
    double speedScale = 1,
    this.modifier = EnemyModifier.none,
  }) : spec = spec,
       small = small,
       elite = elite,
       hp = spec.hp * (small ? 0.5 : 1) * hpScale * (elite ? 2.4 : 1),
       maxHp = spec.hp * (small ? 0.5 : 1) * hpScale * (elite ? 2.4 : 1),
       radius = spec.radius * (small ? 0.6 : 1) * (elite ? 1.28 : 1),
       speed = spec.speed * (small ? 1.25 : 1) * speedScale * (elite ? 0.9 : 1),
       contactDamage = spec.contactDamage {
    if (modifier == EnemyModifier.shielded) {
      maxShield = hp * 0.55;
      shield = maxShield;
    }
    if (modifier == EnemyModifier.swift) {
      speed *= 1.3;
    }
  }

  final EnemySpec spec;
  final bool small;
  final bool elite;
  final EnemyModifier modifier;
  final int id = _nextId++;
  static int _nextId = 1;

  Offset pos;
  Offset dashDir = Offset.zero;
  double hp;
  double maxHp;
  double shield = 0;
  double maxShield = 0;
  double regenTimer = 2.4;
  double radius;
  double speed;
  double contactDamage;
  double hitFlash = 0;
  double actionTimer = 0;
  double fireTimer = 0;
  double stateTimer = 0;
  double orbitAngle = 0;
  double pulse = 0;
  bool dashing = false;
  bool winding = false;

  double get hpRatio => maxHp <= 0 ? 0 : (hp / maxHp).clamp(0.0, 1.0);
  bool get alive => hp > 0;

  void tick(double dt) {
    hitFlash = math.max(0, hitFlash - dt * 5);
    pulse = math.max(0, pulse - dt * 2.4);
  }
}

class Boss {
  Boss(this.spec, this.pos, {double hpScale = 1})
    : hp = spec.maxHp * hpScale,
      maxHp = spec.maxHp * hpScale,
      radius = spec.radius;

  final BossSpec spec;
  Offset pos;
  double hp;
  double maxHp;
  double radius;
  double hitFlash = 0;
  double primaryTimer = 1.4;
  double secondaryTimer = 2.4;
  double teleportTimer = 3.6;
  double dashTimer = 4;
  bool dashing = false;
  Offset dashDir = Offset.zero;
  double spiralAngle = 0;
  bool summoned66 = false;
  bool summoned33 = false;
  double summonFlash = 0;

  // 每层 Boss 的专属机制计时
  int lastPhase = 1;
  double specialTimer = 6.5;
  bool charging = false;
  double chargeTimer = 0;
  double reflectTimer = 0;
  double reflectCooldown = 6;
  double pullTimer = 0;
  Offset? pullPos;

  double get hpRatio => maxHp <= 0 ? 0 : (hp / maxHp).clamp(0.0, 1.0);
  bool get alive => hp > 0;
  int get phase => hpRatio > 0.66 ? 1 : (hpRatio > 0.33 ? 2 : 3);

  void tick(double dt) {
    hitFlash = math.max(0, hitFlash - dt * 5);
    summonFlash = math.max(0, summonFlash - dt * 3);
  }
}

class Bullet {
  Bullet({
    required this.pos,
    required this.velocity,
    required this.radius,
    required this.damage,
    required this.fromPlayer,
    this.pierce = 0,
    this.crit = false,
    this.color = AppColors.gold,
  });

  Offset pos;
  Offset velocity;
  double radius;
  double damage;
  bool fromPlayer;
  int pierce;
  bool crit;
  Color color;
  bool bomb = false;
  double fuse = 0;
  double blastRadius = 0;
  double life = 3.2;
  final Set<int> hitIds = {};

  void tick(double dt) {
    pos += velocity * dt;
    life -= dt;
  }
}

enum PickupKind { coin, heart, item, portal, echo, event }

class Pickup {
  Pickup({
    required this.kind,
    required this.pos,
    this.item,
    this.echoKind,
    this.eventLabel,
    this.cost = 0,
    this.pedestal = false,
  });

  final PickupKind kind;
  Offset pos;
  final ItemDef? item;
  final EnemyKind? echoKind;
  final String? eventLabel;
  final int cost;
  final bool pedestal;
  double bob = 0;
  bool gone = false;
  bool denied = false;
}

/// 监控摄像头：扫视前方锥形区域，持续发现玩家会触发警报。
class SecurityCamera {
  SecurityCamera(this.pos, this.baseAngle) : angle = baseAngle;

  final Offset pos;
  final double baseAngle;
  double angle;
  double sweep = 0;
  double sweepDir = 1;
  double alert = 0;
  double hp = 26;
  double maxHp = 26;
  double cooldown = 0;

  bool get alive => hp > 0;
}

class Obstacle {
  Obstacle(this.pos, this.radius);

  final Offset pos;
  final double radius;
}

class Particle {
  Particle({
    required this.pos,
    required this.velocity,
    required this.color,
    required this.life,
    this.size = 2.4,
  }) : maxLife = life;

  Offset pos;
  Offset velocity;
  Color color;
  double life;
  double maxLife;
  double size;

  void tick(double dt) {
    pos += velocity * dt;
    velocity *= 0.94;
    life -= dt;
  }
}

class FloatText {
  FloatText(this.pos, this.text, this.color, {this.size = 12});

  Offset pos;
  String text;
  Color color;
  double size;
  double life = 0.95;
  double maxLife = 0.95;

  void tick(double dt) {
    pos -= Offset(0, 26 * dt);
    life -= dt;
  }
}

/// 命中、爆炸与破盾时扩散的一圈冲击波。
class Shockwave {
  Shockwave({
    required this.pos,
    required this.color,
    this.maxRadius = 40,
    this.life = 0.38,
    this.width = 3,
  }) : maxLife = life;

  Offset pos;
  Color color;
  double maxRadius;
  double life;
  double maxLife;
  double width;

  double get progress => (1 - life / maxLife).clamp(0.0, 1.0);

  void tick(double dt) {
    life -= dt;
  }
}
