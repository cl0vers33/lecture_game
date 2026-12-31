import 'dart:math' as math;
import 'dart:ui';

const double kTwoPi = math.pi * 2;

Offset normalize(Offset vector) {
  final length = vector.distance;
  if (length < 0.0001) return Offset.zero;
  return vector / length;
}

Offset clampLength(Offset vector, double maxLength) {
  final length = vector.distance;
  if (length <= maxLength || length < 0.0001) return vector;
  return vector * (maxLength / length);
}

double clampd(double value, double min, double max) =>
    value < min ? min : (value > max ? max : value);

bool circleHit(Offset a, double radiusA, Offset b, double radiusB) {
  final dx = a.dx - b.dx;
  final dy = a.dy - b.dy;
  final radius = radiusA + radiusB;
  return dx * dx + dy * dy <= radius * radius;
}

Offset rotateVector(Offset vector, double angle) {
  final cos = math.cos(angle);
  final sin = math.sin(angle);
  return Offset(
    vector.dx * cos - vector.dy * sin,
    vector.dx * sin + vector.dy * cos,
  );
}

Offset randomUnit(math.Random random) {
  final angle = random.nextDouble() * kTwoPi;
  return Offset(math.cos(angle), math.sin(angle));
}

double lerpAngle(double from, double to, double t) {
  var diff = (to - from) % kTwoPi;
  if (diff > math.pi) diff -= kTwoPi;
  return from + diff * t;
}
