import 'package:flutter/material.dart';

/// 可操作的异能者：数值全部是「半颗心」为单位的生命值。
class AgentDef {
  final String id;
  final String name;
  final String title;
  final String tagline;
  final String passiveName;
  final String passiveDesc;
  final String startingItem;
  final Color color;
  final Color accent;
  final double maxHp;
  final double speed;
  final double fireInterval;
  final double damage;
  final double bulletSpeed;
  final double bulletRadius;
  final int bullets;
  final int pierce;
  final double critChance;

  const AgentDef({
    required this.id,
    required this.name,
    required this.title,
    required this.tagline,
    required this.passiveName,
    required this.passiveDesc,
    required this.startingItem,
    required this.color,
    required this.accent,
    required this.maxHp,
    required this.speed,
    required this.fireInterval,
    required this.damage,
    required this.bulletSpeed,
    required this.bulletRadius,
    this.bullets = 1,
    this.pierce = 0,
    this.critChance = 0.05,
  });
}

const List<AgentDef> kAgents = [
  AgentDef(
    id: 'gale',
    name: '风间 凛',
    title: '疾风',
    tagline: '「速度，就是我的答案。」',
    passiveName: '残影',
    passiveDesc: '每次击杀提升 2% 射速，最多叠加 20 层',
    startingItem: 'blade_shard',
    color: Color(0xFF49C9F0),
    accent: Color(0xFFA8EFFF),
    maxHp: 7,
    speed: 205,
    fireInterval: 0.185,
    damage: 1.3,
    bulletSpeed: 560,
    bulletRadius: 4.4,
    critChance: 0.05,
  ),
  AgentDef(
    id: 'bulwark',
    name: '岩崎 刚',
    title: '铁壁',
    tagline: '「站住，就是胜利。」',
    passiveName: '不动如山',
    passiveDesc: '进入每个房间时获得 1 层护盾，可抵挡一次伤害',
    startingItem: 'heavy_round',
    color: Color(0xFFF5C542),
    accent: Color(0xFFFFE79B),
    maxHp: 10,
    speed: 160,
    fireInterval: 0.46,
    damage: 3.4,
    bulletSpeed: 440,
    bulletRadius: 8,
    bullets: 1,
    pierce: 1,
    critChance: 0.03,
  ),
  AgentDef(
    id: 'echo',
    name: '白鸟 响',
    title: '共振',
    tagline: '「一声，便是千声。」',
    passiveName: '双生回响',
    passiveDesc: '暴击率 +15%，暴击造成双倍伤害',
    startingItem: 'split_round',
    color: Color(0xFFE23E57),
    accent: Color(0xFFFF9AAF),
    maxHp: 8,
    speed: 176,
    fireInterval: 0.38,
    damage: 2.1,
    bulletSpeed: 510,
    bulletRadius: 5.2,
    bullets: 2,
    critChance: 0.12,
  ),
  AgentDef(
    id: 'aoi',
    name: '十六夜 葵',
    title: '夜刃',
    tagline: '「别回头，影子会咬人。」',
    passiveName: '噬影',
    passiveDesc: '每次击杀回复 0.5 点生命',
    startingItem: 'crit_chip',
    color: Color(0xFF9B6DFF),
    accent: Color(0xFFD3B8FF),
    maxHp: 6,
    speed: 200,
    fireInterval: 0.21,
    damage: 1.7,
    bulletSpeed: 575,
    bulletRadius: 4.6,
    critChance: 0.17,
  ),
  AgentDef(
    id: 'ren',
    name: '神代 莲',
    title: '重奏',
    tagline: '「一枪，就够了。」',
    passiveName: '贯穿',
    passiveDesc: '所有子弹额外穿透 1 个目标',
    startingItem: 'heavy_round',
    color: Color(0xFF4FD1A5),
    accent: Color(0xFFA7F3D0),
    maxHp: 9,
    speed: 168,
    fireInterval: 0.52,
    damage: 3.6,
    bulletSpeed: 430,
    bulletRadius: 7.2,
    pierce: 1,
    critChance: 0.03,
  ),
];

AgentDef agentById(String id) =>
    kAgents.firstWhere((agent) => agent.id == id, orElse: () => kAgents.first);
