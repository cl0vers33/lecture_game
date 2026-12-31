import 'package:flutter/material.dart';

enum ItemRarity { common, rare }

enum ItemIcon {
  blade,
  gear,
  boot,
  split,
  pierce,
  blob,
  capsule,
  spray,
  fang,
  chip,
  magnet,
  vortex,
  shield,
  thorn,
  rage,
  battery,
  feather,
  coil,
}

/// 道具带来的属性修正；全部为叠加值，`fireIntervalMul` 为乘算。
class StatMods {
  final double damage;
  final double fireIntervalMul;
  final double speed;
  final double bulletSpeed;
  final double bulletRadius;
  final double lifesteal;
  final double critChance;
  final double pickupRange;
  final double lowHpBonus;
  final double thorns;
  final int bullets;
  final int pierce;
  final int maxHp;
  final int heal;
  final int shieldPerRoom;
  final double overloadGain;

  const StatMods({
    this.damage = 0,
    this.fireIntervalMul = 1,
    this.speed = 0,
    this.bulletSpeed = 0,
    this.bulletRadius = 0,
    this.lifesteal = 0,
    this.critChance = 0,
    this.pickupRange = 0,
    this.lowHpBonus = 0,
    this.thorns = 0,
    this.bullets = 0,
    this.pierce = 0,
    this.maxHp = 0,
    this.heal = 0,
    this.shieldPerRoom = 0,
    this.overloadGain = 0,
  });
}

class ItemDef {
  final String id;
  final String name;
  final String desc;
  final ItemRarity rarity;
  final ItemIcon icon;
  final Color color;
  final int cost;
  final StatMods mods;

  const ItemDef({
    required this.id,
    required this.name,
    required this.desc,
    required this.rarity,
    required this.icon,
    required this.color,
    required this.cost,
    required this.mods,
  });

  bool get isRare => rarity == ItemRarity.rare;
}

const List<ItemDef> kItems = [
  ItemDef(
    id: 'blade_shard',
    name: '锋刃碎片',
    desc: '伤害 +1.0。棱角分明的碎片，握久了会发烫。',
    rarity: ItemRarity.common,
    icon: ItemIcon.blade,
    color: Color(0xFF9BE36B),
    cost: 15,
    mods: StatMods(damage: 1.0),
  ),
  ItemDef(
    id: 'rapid_gear',
    name: '速射齿轮',
    desc: '射速提升 15%。齿轮转得越快，世界越慢。',
    rarity: ItemRarity.common,
    icon: ItemIcon.gear,
    color: Color(0xFF49C9F0),
    cost: 16,
    mods: StatMods(fireIntervalMul: 0.85),
  ),
  ItemDef(
    id: 'light_boots',
    name: '轻身鞋垫',
    desc: '移动速度 +18。踩上去像踩着一阵风。',
    rarity: ItemRarity.common,
    icon: ItemIcon.boot,
    color: Color(0xFFF5C542),
    cost: 12,
    mods: StatMods(speed: 18),
  ),
  ItemDef(
    id: 'split_round',
    name: '分裂弹头',
    desc: '每次攻击额外发射 1 枚子弹。一颗心，裂成两半。',
    rarity: ItemRarity.rare,
    icon: ItemIcon.split,
    color: Color(0xFFE23E57),
    cost: 28,
    mods: StatMods(bullets: 1),
  ),
  ItemDef(
    id: 'pierce_core',
    name: '穿甲弹芯',
    desc: '子弹可额外穿透 1 个目标。没有墙，只有纸。',
    rarity: ItemRarity.rare,
    icon: ItemIcon.pierce,
    color: Color(0xFFFF8A3D),
    cost: 25,
    mods: StatMods(pierce: 1),
  ),
  ItemDef(
    id: 'heavy_round',
    name: '膨胀弹体',
    desc: '子弹体积 +2、伤害 +0.6。大，就是道理。',
    rarity: ItemRarity.common,
    icon: ItemIcon.blob,
    color: Color(0xFFCE93D8),
    cost: 14,
    mods: StatMods(bulletRadius: 2, damage: 0.6),
  ),
  ItemDef(
    id: 'life_capsule',
    name: '生命胶囊',
    desc: '生命上限 +2 并立即回复。多一颗心，多一次机会。',
    rarity: ItemRarity.rare,
    icon: ItemIcon.capsule,
    color: Color(0xFFE23E57),
    cost: 24,
    mods: StatMods(maxHp: 2),
  ),
  ItemDef(
    id: 'med_spray',
    name: '急救喷剂',
    desc: '立即回复 3 点生命。味道很冲，但很有用。',
    rarity: ItemRarity.common,
    icon: ItemIcon.spray,
    color: Color(0xFF58D68D),
    cost: 10,
    mods: StatMods(heal: 3),
  ),
  ItemDef(
    id: 'blood_fang',
    name: '吸血獠牙',
    desc: '每次击杀回复 0.5 点生命。饥饿会传染。',
    rarity: ItemRarity.rare,
    icon: ItemIcon.fang,
    color: Color(0xFFD63E4B),
    cost: 30,
    mods: StatMods(lifesteal: 0.5),
  ),
  ItemDef(
    id: 'crit_chip',
    name: '暴击芯片',
    desc: '暴击率 +15%。植入后，看谁都像靶心。',
    rarity: ItemRarity.rare,
    icon: ItemIcon.chip,
    color: Color(0xFFFFD54F),
    cost: 26,
    mods: StatMods(critChance: 0.15),
  ),
  ItemDef(
    id: 'magnet_glove',
    name: '磁力手套',
    desc: '拾取范围 +40。伸手之前，东西已经来了。',
    rarity: ItemRarity.common,
    icon: ItemIcon.magnet,
    color: Color(0xFF7C9CFF),
    cost: 10,
    mods: StatMods(pickupRange: 40),
  ),
  ItemDef(
    id: 'vortex_core',
    name: '涡流加速器',
    desc: '子弹速度 +90、伤害 +0.4。快得看不清。',
    rarity: ItemRarity.common,
    icon: ItemIcon.vortex,
    color: Color(0xFF4DD0E1),
    cost: 14,
    mods: StatMods(bulletSpeed: 90, damage: 0.4),
  ),
  ItemDef(
    id: 'shield_gen',
    name: '护盾发生器',
    desc: '进入每个房间时获得 1 层护盾。玻璃也有硬度。',
    rarity: ItemRarity.rare,
    icon: ItemIcon.shield,
    color: Color(0xFF49C9F0),
    cost: 28,
    mods: StatMods(shieldPerRoom: 1),
  ),
  ItemDef(
    id: 'thorn_armor',
    name: '荆棘护甲',
    desc: '接触你的敌人受到 2 点伤害。别随便碰我。',
    rarity: ItemRarity.rare,
    icon: ItemIcon.thorn,
    color: Color(0xFF9CCC65),
    cost: 26,
    mods: StatMods(thorns: 2),
  ),
  ItemDef(
    id: 'rage_core',
    name: '狂怒核心',
    desc: '生命低于 30% 时伤害 +60%。越疼，越强。',
    rarity: ItemRarity.rare,
    icon: ItemIcon.rage,
    color: Color(0xFFFF7043),
    cost: 30,
    mods: StatMods(lowHpBonus: 0.6),
  ),
  ItemDef(
    id: 'surge_battery',
    name: '溢能电池',
    desc: '击杀获得的超载能量 +60%。电还没用完，人先亮了。',
    rarity: ItemRarity.rare,
    icon: ItemIcon.battery,
    color: Color(0xFFFFD54F),
    cost: 27,
    mods: StatMods(overloadGain: 0.6),
  ),
  ItemDef(
    id: 'star_piercer',
    name: '穿星弹芯',
    desc: '子弹额外穿透 1 个目标，弹速 +60。星星也会被串起来。',
    rarity: ItemRarity.rare,
    icon: ItemIcon.pierce,
    color: Color(0xFF5AD1E6),
    cost: 28,
    mods: StatMods(pierce: 1, bulletSpeed: 60),
  ),
  ItemDef(
    id: 'swift_feather',
    name: '疾行羽靴',
    desc: '移速 +26，拾取范围 +25。落脚之处，风先到。',
    rarity: ItemRarity.common,
    icon: ItemIcon.feather,
    color: Color(0xFF9BE36B),
    cost: 13,
    mods: StatMods(speed: 26, pickupRange: 25),
  ),
  ItemDef(
    id: 'resonance_coil',
    name: '共鸣线圈',
    desc: '每次击杀回复 0.35 生命，暴击率 +5%。',
    rarity: ItemRarity.rare,
    icon: ItemIcon.coil,
    color: Color(0xFFE23E57),
    cost: 29,
    mods: StatMods(lifesteal: 0.35, critChance: 0.05),
  ),
  ItemDef(
    id: 'steady_loader',
    name: '稳压枪机',
    desc: '射速提升 12%，子弹体积 +0.8。慢一点，稳很多。',
    rarity: ItemRarity.common,
    icon: ItemIcon.gear,
    color: Color(0xFF7C9CFF),
    cost: 15,
    mods: StatMods(fireIntervalMul: 0.88, bulletRadius: 0.8),
  ),
];

ItemDef itemById(String id) =>
    kItems.firstWhere((item) => item.id == id, orElse: () => kItems.first);
