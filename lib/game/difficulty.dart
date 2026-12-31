import 'package:flutter/material.dart';

import '../core/theme.dart';

/// 三档难度：影响敌人血量、速度、伤害、精英概率与层间回复。
enum Difficulty { standard, hard, nightmare }

class DifficultyDef {
  final Difficulty level;
  final String name;
  final String tagline;
  final String desc;
  final Color color;
  final double enemyHp;
  final double enemySpeed;
  final double enemyDamage;
  final double bossHp;
  final int extraEnemies;
  final double eliteChance;
  final double healBetweenFloors;

  const DifficultyDef({
    required this.level,
    required this.name,
    required this.tagline,
    required this.desc,
    required this.color,
    required this.enemyHp,
    required this.enemySpeed,
    required this.enemyDamage,
    required this.bossHp,
    required this.extraEnemies,
    required this.eliteChance,
    required this.healBetweenFloors,
  });
}

const List<DifficultyDef> kDifficulties = [
  DifficultyDef(
    level: Difficulty.standard,
    name: '标准',
    tagline: '了解回响',
    desc: '敌人更脆、伤害更低，适合熟悉操作。',
    color: AppColors.good,
    enemyHp: 0.85,
    enemySpeed: 0.95,
    enemyDamage: 0.85,
    bossHp: 0.85,
    extraEnemies: 0,
    eliteChance: 0.04,
    healBetweenFloors: 2,
  ),
  DifficultyDef(
    level: Difficulty.hard,
    name: '困难',
    tagline: '正式探索',
    desc: '敌人更硬更快，每房多 1 个敌人，层间只回 1 点。',
    color: AppColors.gold,
    enemyHp: 1.35,
    enemySpeed: 1.08,
    enemyDamage: 1.2,
    bossHp: 1.3,
    extraEnemies: 1,
    eliteChance: 0.16,
    healBetweenFloors: 1,
  ),
  DifficultyDef(
    level: Difficulty.nightmare,
    name: '噩梦',
    tagline: '归零将至',
    desc: '敌人数量与属性全面强化，层间只回复 1 点。',
    color: AppColors.magenta,
    enemyHp: 1.85,
    enemySpeed: 1.18,
    enemyDamage: 1.45,
    bossHp: 1.7,
    extraEnemies: 2,
    eliteChance: 0.3,
    healBetweenFloors: 1,
  ),
];

DifficultyDef difficultyDef(Difficulty level) => kDifficulties[level.index];

extension DifficultyX on Difficulty {
  DifficultyDef get def => difficultyDef(this);
  String get label => def.name;
  Color get color => def.color;
}
