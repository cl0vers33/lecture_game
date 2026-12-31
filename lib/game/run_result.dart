import 'agent_defs.dart';
import 'difficulty.dart';
import 'item_defs.dart';

/// 一局探索的最终成绩，用来驱动结算页与战绩记录。
class RunResult {
  RunResult({
    required this.agent,
    required this.win,
    required this.floorReached,
    required this.roomsCleared,
    required this.kills,
    required this.coins,
    required this.seconds,
    required this.hitsTaken,
    required this.items,
    this.difficulty = Difficulty.hard,
  });

  final AgentDef agent;
  final Difficulty difficulty;
  final bool win;
  final int floorReached;
  final int roomsCleared;
  final int kills;
  final int coins;
  final double seconds;
  final int hitsTaken;
  final List<ItemDef> items;

  String get rating {
    if (win) return hitsTaken <= 4 ? 'S' : 'A';
    return switch (floorReached) {
      >= 5 => 'A',
      >= 3 => 'B',
      _ => 'C',
    };
  }

  String get ratingLabel => switch (rating) {
    'S' => '完美回响',
    'A' => '优秀的异能者',
    'B' => '还在适应',
    _ => '刚刚开始',
  };

  String get timeLabel {
    final total = seconds.round();
    final minutes = (total ~/ 60).toString().padLeft(2, '0');
    final rest = (total % 60).toString().padLeft(2, '0');
    return '$minutes:$rest';
  }
}
