import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 轻量音效管理器：用一个小播放器池，避免连打时声音互相打断。
/// 音频资源由 `tool/gen_audio.dart` 合成生成，无版权问题。
class AudioManager {
  final List<AudioPlayer> _pool = [];
  int _cursor = 0;
  bool enabled = true;
  bool _ready = false;

  Future<void> _ensureReady() async {
    if (_ready) return;
    _ready = true;
    for (var i = 0; i < 4; i++) {
      final player = AudioPlayer();
      try {
        await player.setReleaseMode(ReleaseMode.stop);
      } catch (_) {
        // 某些平台不支持该设置，忽略即可
      }
      _pool.add(player);
    }
  }

  Future<void> play(String name) async {
    if (!enabled) return;
    try {
      await _ensureReady();
      if (_pool.isEmpty) return;
      final player = _pool[_cursor % _pool.length];
      _cursor++;
      await player.stop();
      await player.play(AssetSource('audio/$name.wav'), volume: 0.8);
    } catch (_) {
      // 音效失败不影响游戏流程
    }
  }

  Future<void> dispose() async {
    for (final player in _pool) {
      try {
        await player.dispose();
      } catch (_) {}
    }
    _pool.clear();
    _ready = false;
  }
}

final audioManagerProvider = Provider<AudioManager>((ref) {
  final manager = AudioManager();
  ref.onDispose(manager.dispose);
  return manager;
});
