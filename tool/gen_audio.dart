import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// 合成游戏音效，生成 assets/audio/*.wav（16-bit / 22.05kHz / 单声道）。
/// 运行：dart run tool/gen_audio.dart
void main() {
  const rate = 22050;
  final dir = Directory('assets/audio');
  dir.createSync(recursive: true);

  final sounds = <String, List<double>>{
    'click': _click(rate),
    'hit': _hit(rate),
    'hit_heavy': _hitHeavy(rate),
    'perfect': _perfect(rate),
    'good': _good(rate),
    'miss': _miss(rate),
    'heal': _heal(rate),
    'dodge': _dodge(rate),
    'skill': _skill(rate),
    'win': _win(rate),
    'lose': _lose(rate),
    'shoot': _shoot(rate),
    'enemy_hit': _enemyHit(rate),
    'explode': _explode(rate),
    'coin': _coin(rate),
    'pickup': _pickup(rate),
  };

  sounds.forEach((name, samples) {
    final file = File('${dir.path}/$name.wav');
    file.writeAsBytesSync(_wav(samples, rate));
    stdout.writeln('${file.path}  ${file.lengthSync()} bytes');
  });
}

List<double> _click(int rate) {
  final n = (rate * 0.06).round();
  return List.generate(n, (i) {
    final t = i / rate;
    return math.sin(2 * math.pi * 880 * t) * math.exp(-t * 55) * 0.5;
  });
}

List<double> _hit(int rate) {
  final n = (rate * 0.18).round();
  final random = math.Random(7);
  return List.generate(n, (i) {
    final t = i / rate;
    final thump =
        math.sin(2 * math.pi * (150 - 500 * t).clamp(50, 200) * t) *
        math.exp(-t * 26);
    final noise = (random.nextDouble() * 2 - 1) * math.exp(-t * 42);
    return _softClip((thump * 0.8 + noise * 0.45) * 0.9);
  });
}

List<double> _hitHeavy(int rate) {
  final n = (rate * 0.36).round();
  final random = math.Random(11);
  return List.generate(n, (i) {
    final t = i / rate;
    final boom = math.sin(2 * math.pi * (70 - 40 * t) * t) * math.exp(-t * 12);
    final noise = (random.nextDouble() * 2 - 1) * math.exp(-t * 16);
    return _softClip(boom * 0.9 + noise * 0.55);
  });
}

List<double> _perfect(int rate) {
  final n = (rate * 0.5).round();
  return List.generate(n, (i) {
    final t = i / rate;
    final a = math.sin(2 * math.pi * 880 * t) * math.exp(-t * 8);
    final b =
        math.sin(2 * math.pi * 1320 * t) *
        math.exp(-t * 6) *
        (t > 0.05 ? 1 : 0);
    final shimmer = math.sin(2 * math.pi * 2640 * t) * math.exp(-t * 14) * 0.25;
    return _softClip((a * 0.5 + b * 0.4 + shimmer) * 0.8);
  });
}

List<double> _good(int rate) {
  final n = (rate * 0.3).round();
  return List.generate(n, (i) {
    final t = i / rate;
    return math.sin(2 * math.pi * 660 * t) * math.exp(-t * 9) * 0.55;
  });
}

List<double> _miss(int rate) {
  final n = (rate * 0.28).round();
  return List.generate(n, (i) {
    final t = i / rate;
    final square = (math.sin(2 * math.pi * 150 * t) >= 0 ? 1.0 : -1.0);
    return _softClip(square * math.exp(-t * 10) * 0.28);
  });
}

List<double> _heal(int rate) {
  final n = (rate * 0.55).round();
  const notes = [523.25, 659.25, 783.99];
  return List.generate(n, (i) {
    final t = i / rate;
    final segment = (t * 6).floor().clamp(0, notes.length - 1);
    final local = t - segment / 6;
    final freq = notes[segment];
    final env = math.exp(-local * 5) * (t < 0.03 ? t / 0.03 : 1);
    return math.sin(2 * math.pi * freq * t) * env * 0.45;
  });
}

List<double> _dodge(int rate) {
  final n = (rate * 0.22).round();
  final random = math.Random(3);
  return List.generate(n, (i) {
    final t = i / rate;
    final freq = 1400 - 900 * (t / 0.22);
    final noise = (random.nextDouble() * 2 - 1) * 0.2;
    return _softClip(
      (math.sin(2 * math.pi * freq * t) * 0.4 + noise) * math.exp(-t * 9),
    );
  });
}

List<double> _skill(int rate) {
  final n = (rate * 0.65).round();
  final random = math.Random(5);
  return List.generate(n, (i) {
    final t = i / rate;
    final freq = 180 + 1300 * t;
    final sweep = math.sin(2 * math.pi * freq * t) * 0.35;
    final shimmer = math.sin(2 * math.pi * (1800 + 600 * t) * t) * 0.18;
    final thump = math.sin(2 * math.pi * 90 * t) * math.exp(-t * 14) * 0.5;
    final noise = (random.nextDouble() * 2 - 1) * 0.1 * math.exp(-t * 4);
    return _softClip(
      (sweep + shimmer + thump + noise) * (t < 0.02 ? t / 0.02 : 1),
    );
  });
}

List<double> _win(int rate) {
  final n = (rate * 1.1).round();
  const notes = [523.25, 659.25, 783.99, 1046.5];
  return List.generate(n, (i) {
    final t = i / rate;
    var value = 0.0;
    for (var k = 0; k < notes.length; k++) {
      final start = k * 0.14;
      if (t < start) continue;
      final local = t - start;
      value +=
          math.sin(2 * math.pi * notes[k] * t) * math.exp(-local * 3.2) * 0.32;
    }
    return _softClip(value);
  });
}

List<double> _lose(int rate) {
  final n = (rate * 1.1).round();
  const notes = [392.0, 329.63, 261.63];
  return List.generate(n, (i) {
    final t = i / rate;
    var value = 0.0;
    for (var k = 0; k < notes.length; k++) {
      final start = k * 0.18;
      if (t < start) continue;
      final local = t - start;
      value +=
          math.sin(2 * math.pi * notes[k] * t) * math.exp(-local * 2.6) * 0.34;
    }
    return _softClip(value);
  });
}

List<double> _shoot(int rate) {
  final n = (rate * 0.1).round();
  return List.generate(n, (i) {
    final t = i / rate;
    final freq = 980 - 620 * t;
    return _softClip(
      math.sin(2 * math.pi * freq * t) * math.exp(-t * 34) * 0.4,
    );
  });
}

List<double> _enemyHit(int rate) {
  final n = (rate * 0.1).round();
  final random = math.Random(17);
  return List.generate(n, (i) {
    final t = i / rate;
    final tone = math.sin(2 * math.pi * (320 - 900 * t).clamp(90, 340) * t);
    final noise = (random.nextDouble() * 2 - 1) * 0.5;
    return _softClip((tone * 0.6 + noise * 0.4) * math.exp(-t * 30) * 0.7);
  });
}

List<double> _explode(int rate) {
  final n = (rate * 0.55).round();
  final random = math.Random(23);
  return List.generate(n, (i) {
    final t = i / rate;
    final boom = math.sin(2 * math.pi * (60 - 30 * t) * t) * math.exp(-t * 8);
    final noise = (random.nextDouble() * 2 - 1) * math.exp(-t * 9);
    return _softClip((boom * 0.9 + noise * 0.6) * 1.0);
  });
}

List<double> _coin(int rate) {
  final n = (rate * 0.16).round();
  const notes = [1318.5, 1760.0];
  return List.generate(n, (i) {
    final t = i / rate;
    final index = t < 0.07 ? 0 : 1;
    final local = index == 0 ? t : t - 0.07;
    return math.sin(2 * math.pi * notes[index] * t) *
        math.exp(-local * 26) *
        0.32;
  });
}

List<double> _pickup(int rate) {
  final n = (rate * 0.4).round();
  const notes = [659.25, 880.0, 1174.66];
  return List.generate(n, (i) {
    final t = i / rate;
    final index = (t * 9).floor().clamp(0, 2);
    final local = t - index / 9;
    return _softClip(
      math.sin(2 * math.pi * notes[index] * t) * math.exp(-local * 6) * 0.38,
    );
  });
}

double _softClip(double value) {
  if (value > 0.95) return 0.95;
  if (value < -0.95) return -0.95;
  return value;
}

Uint8List _wav(List<double> samples, int sampleRate) {
  final dataSize = samples.length * 2;
  final bytes = BytesBuilder();

  void writeString(String value) => bytes.add(value.codeUnits);
  void writeUint32(int value) {
    final data = ByteData(4)..setUint32(0, value, Endian.little);
    bytes.add(data.buffer.asUint8List());
  }

  void writeUint16(int value) {
    final data = ByteData(2)..setUint16(0, value, Endian.little);
    bytes.add(data.buffer.asUint8List());
  }

  writeString('RIFF');
  writeUint32(36 + dataSize);
  writeString('WAVE');
  writeString('fmt ');
  writeUint32(16);
  writeUint16(1);
  writeUint16(1);
  writeUint32(sampleRate);
  writeUint32(sampleRate * 2);
  writeUint16(2);
  writeUint16(16);
  writeString('data');
  writeUint32(dataSize);

  final pcm = ByteData(dataSize);
  for (var i = 0; i < samples.length; i++) {
    final value = (samples[i].clamp(-1.0, 1.0) * 32000).round();
    pcm.setInt16(i * 2, value, Endian.little);
  }
  bytes.add(pcm.buffer.asUint8List());

  return bytes.toBytes();
}
