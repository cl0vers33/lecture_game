import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stand_duel/core/audio_manager.dart';
import 'package:stand_duel/game/agent_defs.dart';
import 'package:stand_duel/game/dungeon.dart';
import 'package:stand_duel/game/entities.dart';
import 'package:stand_duel/game/enemy_defs.dart';
import 'package:stand_duel/game/game_world.dart';
import 'package:stand_duel/game/input_state.dart';
import 'package:stand_duel/game/item_defs.dart';

GameWorld _world({required int seed, AgentDef? agent}) {
  final audio = AudioManager()..enabled = false;
  return GameWorld(agent: agent ?? kAgents.first, audio: audio, seed: seed);
}

void main() {
  group('地牢生成', () {
    test('每层房间数正确且 Boss/商店/宝箱齐全', () {
      final expectedRooms = {1: 9, 2: 10, 3: 11};
      for (final floor in [1, 2, 3]) {
        final map = generateFloor(floor, Random(floor));
        expect(map.rooms.length, expectedRooms[floor]);
        expect(map.rooms.where((room) => room.type == RoomType.boss).length, 1);
        expect(map.shop, isNotNull);
        expect(map.treasure, isNotNull);
        expect(map.shop, isNot(map.treasure));
      }
    });

    test('所有房间连通且门双向连接', () {
      for (final floor in [1, 2, 3]) {
        final map = generateFloor(floor, Random(100 + floor));
        final visited = <RoomNode>{map.start};
        final queue = <RoomNode>[map.start];
        while (queue.isNotEmpty) {
          final current = queue.removeAt(0);
          for (final next in current.links) {
            if (visited.add(next)) queue.add(next);
          }
        }
        expect(visited.length, map.rooms.length);
        for (final room in map.rooms) {
          for (final next in room.links) {
            expect(next.links.contains(room), isTrue, reason: '房间连接必须双向');
          }
        }
      }
    });

    test('相同种子生成相同布局', () {
      final a = generateFloor(2, Random(42));
      final b = generateFloor(2, Random(42));
      expect(a.rooms.length, b.rooms.length);
      expect(a.boss.gx, b.boss.gx);
      expect(a.boss.gy, b.boss.gy);
      expect(a.shop?.gx, b.shop?.gx);
      expect(a.treasure?.gy, b.treasure?.gy);
    });
  });

  group('异能者与道具', () {
    test('道具加成叠加生效', () {
      final player = Player(kAgents[2]);
      final bullets = player.bullets;
      final interval = player.fireInterval;
      final maxHp = player.maxHp;

      player.applyItem(itemById('split_round'));
      expect(player.bullets, bullets + 1);

      player.applyItem(itemById('rapid_gear'));
      expect(player.fireInterval, lessThan(interval));

      player.applyItem(itemById('life_capsule'));
      expect(player.maxHp, maxHp + 2);
      expect(player.hp, lessThanOrEqualTo(player.maxHp));
    });

    test('低血量狂怒核心提升伤害', () {
      final player = Player(kAgents.first);
      player.applyItem(itemById('rage_core'));
      final normal = player.damageNow;
      player.hp = player.maxHp * 0.2;
      expect(player.damageNow, greaterThan(normal));
    });

    test('异能超载在能量满时激活并自动结束', () {
      final player = Player(kAgents.first);
      expect(player.gainOverload(90), isFalse);
      expect(player.overloadActive, isFalse);
      expect(player.gainOverload(20), isTrue);
      expect(player.overloadActive, isTrue);
      expect(player.damageNow, greaterThan(player.damage));
      for (var i = 0; i < 400; i++) {
        player.tick(1 / 60);
      }
      expect(player.overloadActive, isFalse);
      expect(player.overload, 0);
    });
  });

  group('游戏世界', () {
    test('初始化后进入起始房间', () {
      final world = _world(seed: 3);
      world.resize(const Size(390, 844));
      expect(world.map.rooms.length, 9);
      expect(world.room.type, RoomType.start);
      expect(world.player.hp, world.player.maxHp);
      expect(world.boss, isNull);
      world.dispose();
    });

    test('深层词条：护盾与迅捷生效', () {
      final shielded = Enemy(
        kEnemySpecs[EnemyKind.tank]!,
        Offset.zero,
        modifier: EnemyModifier.shielded,
      );
      expect(shielded.shield, greaterThan(0));
      expect(shielded.maxShield, greaterThan(0));

      final normal = Enemy(kEnemySpecs[EnemyKind.chaser]!, Offset.zero);
      final swift = Enemy(
        kEnemySpecs[EnemyKind.chaser]!,
        Offset.zero,
        modifier: EnemyModifier.swift,
      );
      expect(swift.speed, greaterThan(normal.speed));
    });

    test('吸收回响获得强化，满槽后触发共鸣爆发', () {
      final world = _world(seed: 21);
      world.resize(const Size(390, 844));
      world.player.pos = world.field.center;
      final startSpeed = world.player.speed;

      world.pickups.add(
        Pickup(
          kind: PickupKind.echo,
          pos: world.player.pos,
          echoKind: EnemyKind.chaser,
        ),
      );
      world.update(1 / 60, InputState());
      expect(world.player.echoes.length, 1);
      expect(world.player.speed, greaterThan(startSpeed));

      world.pickups.add(
        Pickup(
          kind: PickupKind.echo,
          pos: world.player.pos,
          echoKind: EnemyKind.shooter,
        ),
      );
      world.update(1 / 60, InputState());
      expect(world.player.echoes.length, 2);

      world.pickups.add(
        Pickup(
          kind: PickupKind.echo,
          pos: world.player.pos,
          echoKind: EnemyKind.tank,
        ),
      );
      world.update(1 / 60, InputState());
      expect(world.player.echoes.length, 1);
      expect(world.player.echoes.first, EnemyKind.tank);
      world.dispose();
    });

    test('持续射击可以击杀敌人并掉落金币', () {
      final world = _world(seed: 5);
      world.resize(const Size(390, 844));
      world.player.pos = world.field.center;
      world.enemies.add(
        Enemy(
          kEnemySpecs[EnemyKind.chaser]!,
          world.field.center + const Offset(110, 0),
        ),
      );
      final input = InputState()..aim = const Offset(1, 0);
      for (var i = 0; i < 150; i++) {
        world.update(1 / 60, input);
      }
      expect(world.kills, greaterThanOrEqualTo(1));
      expect(
        world.pickups.where((pickup) => pickup.kind == PickupKind.coin),
        isNotEmpty,
      );
      world.dispose();
    });

    test('敌人接触会扣血并进入无敌时间', () {
      final world = _world(seed: 9);
      world.resize(const Size(390, 844));
      world.player.pos = world.field.center;
      final startHp = world.player.hp;
      world.enemies.add(
        Enemy(kEnemySpecs[EnemyKind.tank]!, world.field.center),
      );
      world.update(1 / 60, InputState());
      expect(world.player.hp, lessThan(startHp));
      expect(world.player.invuln, greaterThan(0));
      world.dispose();
    });

    test('Boss 会周期性发射弹幕', () {
      final world = _world(seed: 11);
      world.resize(const Size(390, 844));
      world.enterRoomForTest(world.map.boss);
      for (var i = 0; i < 200; i++) {
        world.update(1 / 60, InputState());
      }
      expect(world.bullets.where((bullet) => !bullet.fromPlayer), isNotEmpty);
      world.dispose();
    });

    test('Boss 房会生成 Boss，击败后开启传送门', () {
      final world = _world(seed: 11);
      world.resize(const Size(390, 844));
      final bossRoom = world.map.boss;
      world.enterRoomForTest(bossRoom);
      expect(world.boss, isNotNull);
      expect(world.boss!.spec.floor, 1);
      world.defeatBossForTest();
      expect(world.boss, isNull);
      expect(world.room.cleared, isTrue);
      expect(
        world.pickups.where((pickup) => pickup.kind == PickupKind.portal),
        isNotEmpty,
      );
      world.dispose();
    });
  });
}
