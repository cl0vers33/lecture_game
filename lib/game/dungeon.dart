import 'dart:math';

enum RoomType { start, combat, shop, treasure, boss }

enum RoomDir { up, right, down, left }

const Map<RoomDir, (int, int)> _offsets = {
  RoomDir.up: (0, -1),
  RoomDir.right: (1, 0),
  RoomDir.down: (0, 1),
  RoomDir.left: (-1, 0),
};

class RoomNode {
  RoomNode(this.gx, this.gy, this.type);

  final int gx;
  final int gy;
  RoomType type;
  final List<RoomNode> links = [];
  bool visited = false;
  bool cleared = false;
  bool entered = false;
  int seed = 0;

  bool get isBoss => type == RoomType.boss;
  bool get isCombat => type == RoomType.combat || type == RoomType.boss;

  RoomNode? linked(RoomDir dir) {
    final offset = _offsets[dir]!;
    for (final room in links) {
      if (room.gx == gx + offset.$1 && room.gy == gy + offset.$2) return room;
    }
    return null;
  }
}

class FloorMap {
  FloorMap({
    required this.floor,
    required this.rooms,
    required this.start,
    required this.boss,
    required this.shop,
    required this.treasure,
  });

  final int floor;
  final List<RoomNode> rooms;
  final RoomNode start;
  final RoomNode boss;
  final RoomNode? shop;
  final RoomNode? treasure;

  RoomNode? roomAt(int gx, int gy) {
    for (final room in rooms) {
      if (room.gx == gx && room.gy == gy) return room;
    }
    return null;
  }
}

/// 随机生成一层以撒式房间网格：从中心生长，最远的房间放 Boss。
FloorMap generateFloor(int floor, Random random) {
  final target = switch (floor) {
    1 => 9,
    2 => 10,
    _ => 11,
  };
  final rooms = <RoomNode>[];

  RoomNode add(int gx, int gy) {
    final node = RoomNode(gx, gy, RoomType.combat);
    rooms.add(node);
    return node;
  }

  final start = add(3, 3);
  start.type = RoomType.start;

  var guard = 0;
  while (rooms.length < target && guard < 600) {
    guard++;
    final candidates = <(int, int)>[];
    for (final room in rooms) {
      for (final offset in _offsets.values) {
        final nx = room.gx + offset.$1;
        final ny = room.gy + offset.$2;
        if (nx < 0 || ny < 0 || nx > 6 || ny > 6) continue;
        if (rooms.any((r) => r.gx == nx && r.gy == ny)) continue;
        final cell = (nx, ny);
        if (!candidates.contains(cell)) candidates.add(cell);
      }
    }
    if (candidates.isEmpty) break;

    final cell = candidates[random.nextInt(candidates.length)];
    final node = add(cell.$1, cell.$2);
    final adjacent = rooms
        .where(
          (r) =>
              r != node && (r.gx - node.gx).abs() + (r.gy - node.gy).abs() == 1,
        )
        .toList();
    if (adjacent.isNotEmpty) {
      final parent = adjacent[random.nextInt(adjacent.length)];
      node.links.add(parent);
      parent.links.add(node);
    }
  }

  // BFS 距离：最远的房间作为 Boss 房
  final distances = <RoomNode, int>{start: 0};
  final queue = <RoomNode>[start];
  while (queue.isNotEmpty) {
    final current = queue.removeAt(0);
    for (final next in current.links) {
      if (!distances.containsKey(next)) {
        distances[next] = distances[current]! + 1;
        queue.add(next);
      }
    }
  }

  final ordered = rooms.where((room) => room != start).toList()
    ..sort((a, b) => (distances[b] ?? 0).compareTo(distances[a] ?? 0));
  final boss = ordered.first;
  boss.type = RoomType.boss;

  final deadEnds = ordered
      .where((room) => room != boss && room.links.length == 1)
      .toList();
  RoomNode? shop = deadEnds.isNotEmpty ? deadEnds.removeAt(0) : null;
  RoomNode? treasure = deadEnds.isNotEmpty ? deadEnds.removeAt(0) : null;

  final rest = ordered
      .where((room) => room != boss && room != shop && room != treasure)
      .toList();
  shop ??= rest.isNotEmpty ? rest.removeAt(0) : null;
  treasure ??= rest.isNotEmpty ? rest.removeAt(0) : null;
  shop?.type = RoomType.shop;
  treasure?.type = RoomType.treasure;

  for (final room in rooms) {
    room.seed = random.nextInt(1 << 30);
  }

  return FloorMap(
    floor: floor,
    rooms: rooms,
    start: start,
    boss: boss,
    shop: shop,
    treasure: treasure,
  );
}
