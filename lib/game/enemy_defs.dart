import 'package:flutter/material.dart';

enum EnemyKind {
  chaser,
  shooter,
  charger,
  exploder,
  splitter,
  tank,
  sniper,
  orbiter,
  healer,
  bomber,
}

class EnemySpec {
  final EnemyKind kind;
  final String name;
  final String desc;
  final double hp;
  final double speed;
  final double radius;
  final double contactDamage;
  final Color color;

  const EnemySpec({
    required this.kind,
    required this.name,
    required this.desc,
    required this.hp,
    required this.speed,
    required this.radius,
    required this.contactDamage,
    required this.color,
  });
}

const Map<EnemyKind, EnemySpec> kEnemySpecs = {
  EnemyKind.chaser: EnemySpec(
    kind: EnemyKind.chaser,
    name: '游荡者',
    desc: '被异响吸引的失序者，只会做一件事：靠近你。',
    hp: 3,
    speed: 74,
    radius: 16,
    contactDamage: 2,
    color: Color(0xFFE8637A),
  ),
  EnemyKind.shooter: EnemySpec(
    kind: EnemyKind.shooter,
    name: '凝视者',
    desc: '远远地看着你，然后把视线变成子弹。',
    hp: 3,
    speed: 44,
    radius: 15,
    contactDamage: 2,
    color: Color(0xFFB57BFF),
  ),
  EnemyKind.charger: EnemySpec(
    kind: EnemyKind.charger,
    name: '突进者',
    desc: '蓄力时会亮起红线，然后笔直地撞过来。',
    hp: 5,
    speed: 60,
    radius: 17,
    contactDamage: 2,
    color: Color(0xFFFF9F45),
  ),
  EnemyKind.exploder: EnemySpec(
    kind: EnemyKind.exploder,
    name: '沸点',
    desc: '身体里的回响压不住了，靠近就会引爆。',
    hp: 3,
    speed: 88,
    radius: 15,
    contactDamage: 2,
    color: Color(0xFF9BE36B),
  ),
  EnemyKind.splitter: EnemySpec(
    kind: EnemyKind.splitter,
    name: '分裂体',
    desc: '打碎它，只会得到两个更小的它。',
    hp: 4,
    speed: 68,
    radius: 18,
    contactDamage: 2,
    color: Color(0xFF4DD0E1),
  ),
  EnemyKind.tank: EnemySpec(
    kind: EnemyKind.tank,
    name: '承重者',
    desc: '缓慢、沉重、几乎打不穿，但金币很多。',
    hp: 10,
    speed: 34,
    radius: 24,
    contactDamage: 3,
    color: Color(0xFF7C9CFF),
  ),
  EnemyKind.sniper: EnemySpec(
    kind: EnemyKind.sniper,
    name: '狙击者',
    desc: '拉开距离后蓄力，红线锁定的方向会射出一发高速弹。',
    hp: 4,
    speed: 42,
    radius: 15,
    contactDamage: 2,
    color: Color(0xFF5AD1E6),
  ),
  EnemyKind.orbiter: EnemySpec(
    kind: EnemyKind.orbiter,
    name: '环绕者',
    desc: '贴着你的外围绕圈，边走边把子弹撒进来。',
    hp: 5,
    speed: 58,
    radius: 16,
    contactDamage: 2,
    color: Color(0xFFC77DFF),
  ),
  EnemyKind.healer: EnemySpec(
    kind: EnemyKind.healer,
    name: '共鸣者',
    desc: '自己不擅战斗，却会不断修补周围同伴的伤口。',
    hp: 6,
    speed: 50,
    radius: 17,
    contactDamage: 2,
    color: Color(0xFF69E08A),
  ),
  EnemyKind.bomber: EnemySpec(
    kind: EnemyKind.bomber,
    name: '轰炸者',
    desc: '把压不住的噪音抛向你脚边，落点会先闪一下。',
    hp: 5,
    speed: 46,
    radius: 17,
    contactDamage: 2,
    color: Color(0xFFFF7043),
  ),
};

class BossSpec {
  final String id;
  final String name;
  final String title;
  final String desc;
  final Color color;
  final double maxHp;
  final double radius;
  final double contactDamage;
  final int floor;

  const BossSpec({
    required this.id,
    required this.name,
    required this.title,
    required this.desc,
    required this.color,
    required this.maxHp,
    required this.radius,
    required this.contactDamage,
    required this.floor,
  });
}

const List<BossSpec> kBosses = [
  BossSpec(
    id: 'lowfreq',
    name: '低频',
    title: '第一层 · 音波暴走',
    desc: '失控的共振体，把整栋楼的心跳当成鼓点。',
    color: Color(0xFFB57BFF),
    maxHp: 95,
    radius: 46,
    contactDamage: 3,
    floor: 1,
  ),
  BossSpec(
    id: 'mirror',
    name: '镜面',
    title: '第二层 · 镜像迷宫',
    desc: '复制你的位置，也复制你的恐惧。',
    color: Color(0xFF4DD0E1),
    maxHp: 130,
    radius: 48,
    contactDamage: 3,
    floor: 2,
  ),
  BossSpec(
    id: 'entropy',
    name: '熵',
    title: '第三层 · 噪音核心',
    desc: '当所有回响叠加在一起，剩下的只有噪音。',
    color: Color(0xFFE23E57),
    maxHp: 165,
    radius: 52,
    contactDamage: 4,
    floor: 3,
  ),
  BossSpec(
    id: 'ironveil',
    name: '铁幕',
    title: '第四层 · 钢铁回廊',
    desc: '整层楼的防御系统拧成了一个拳头，只会向前碾压。',
    color: Color(0xFF9AA8BC),
    maxHp: 195,
    radius: 50,
    contactDamage: 4,
    floor: 4,
  ),
  BossSpec(
    id: 'mother',
    name: '回声母体',
    title: '第五层 · 归零塔顶',
    desc: '所有被吞下的回响都在这里呼吸，它才是这座塔的心脏。',
    color: Color(0xFFFFC857),
    maxHp: 235,
    radius: 54,
    contactDamage: 5,
    floor: 5,
  ),
];
