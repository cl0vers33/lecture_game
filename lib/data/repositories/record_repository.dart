import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../game/difficulty.dart';
import '../../game/run_result.dart';

/// 一条探索记录：到达层数、清空房间、击杀与存活时间。
class RunRecord {
  final String agentId;
  final String agentName;
  final bool win;
  final int floor;
  final int rooms;
  final int kills;
  final double seconds;
  final DateTime time;
  final Difficulty difficulty;

  const RunRecord({
    required this.agentId,
    required this.agentName,
    required this.win,
    required this.floor,
    required this.rooms,
    required this.kills,
    required this.seconds,
    required this.time,
    this.difficulty = Difficulty.hard,
  });

  factory RunRecord.fromResult(RunResult result) => RunRecord(
    agentId: result.agent.id,
    agentName: result.agent.name,
    win: result.win,
    floor: result.floorReached,
    rooms: result.roomsCleared,
    kills: result.kills,
    seconds: result.seconds,
    time: DateTime.now(),
    difficulty: result.difficulty,
  );

  String get timeLabel {
    final total = seconds.round();
    return '${(total ~/ 60).toString().padLeft(2, '0')}:'
        '${(total % 60).toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> toJson() => {
    'agentId': agentId,
    'agentName': agentName,
    'win': win,
    'floor': floor,
    'rooms': rooms,
    'kills': kills,
    'seconds': seconds,
    'time': time.toIso8601String(),
    'difficulty': difficulty.name,
  };

  factory RunRecord.fromJson(Map<String, dynamic> json) => RunRecord(
    agentId: json['agentId'] as String? ?? '',
    agentName: json['agentName'] as String? ?? '',
    win: json['win'] as bool? ?? false,
    floor: (json['floor'] as num?)?.toInt() ?? 1,
    rooms: (json['rooms'] as num?)?.toInt() ?? 0,
    kills: (json['kills'] as num?)?.toInt() ?? 0,
    seconds: (json['seconds'] as num?)?.toDouble() ?? 0,
    time: DateTime.tryParse(json['time'] as String? ?? '') ?? DateTime.now(),
    difficulty: Difficulty.values.firstWhere(
      (level) => level.name == json['difficulty'],
      orElse: () => Difficulty.hard,
    ),
  );
}

class RunRecordRepository {
  static const _key = 'run_records_v1';
  static const _maxRecords = 30;

  Future<List<RunRecord>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return [];
      final list = json.decode(raw) as List<dynamic>;
      return list
          .map((entry) => RunRecord.fromJson(entry as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> add(RunRecord record) async {
    try {
      final list = await load();
      list.insert(0, record);
      if (list.length > _maxRecords) {
        list.removeRange(_maxRecords, list.length);
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        json.encode(list.map((entry) => entry.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {}
  }
}

final runRecordRepositoryProvider = Provider<RunRecordRepository>(
  (ref) => RunRecordRepository(),
);

final runRecordsProvider = FutureProvider<List<RunRecord>>(
  (ref) => ref.watch(runRecordRepositoryProvider).load(),
);
