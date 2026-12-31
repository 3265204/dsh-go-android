import 'dart:math' as math;
import 'dart:ui';

import './brand_glyph.g.dart';

typedef _G = BrandGlyph;

/// One pose of the line whale. The default pose is the complete SVG.
class WhaleArt {
  const WhaleArt({
    this.outline = 1,
    this.eye = 1,
    this.sprout = 1,
    this.drop = 1,
    this.mist = 1,
    this.lift = 0,
    this.tilt = 0,
    this.flick = 0,
    this.blink = 0,
  });

  final double outline;
  final double eye;
  final double sprout;
  final double drop;
  final double mist;
  final double lift;
  final double tilt;
  final double flick;
  final double blink;

  /// One stroke and breath, with the flukes leading the rise of the head.
  /// Both ends are the resting pose, so the same cycle works as a greeting.
  factory WhaleArt.swim(double phase) {
    final angle = phase * 2 * math.pi;
    final rise = (1 - math.cos(angle)) / 2;
    final kick = math.sin(angle);
    final blink = ((phase - 0.68).abs() / 0.05).clamp(0.0, 1.0);
    return WhaleArt(
      lift: 2.6 * rise,
      tilt: 0.04 * kick,
      flick: -5.5 * kick,
      sprout: 1 + 0.16 * rise - 0.08 * kick,
      drop: 1 + 0.32 * rise - 0.09 * kick,
      mist: 1 + 0.39 * rise - 0.17 * kick,
      blink: 1 - blink * blink * (3 - 2 * blink),
    );
  }

  /// Centre the drawing on [center]. Tiles use the same optical offset as Android.
  void paint(Canvas canvas, Color color, {required Offset center, required double scale, bool tile = false}) {
    final ink = tile ? _G.launcherCenter : _G.box.center;
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(scale)
      ..translate(0, -lift)
      ..rotate(tilt)
      ..translate(-ink.dx, -ink.dy);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    if (outline >= 1) {
      canvas
        ..drawPath(flick == 0 ? _G.ventral : _G.ventralAt(flick), stroke..strokeWidth = _G.ventralWidth)
        ..drawPath(flick == 0 ? _G.fluke : _G.flukeAt(flick), stroke..strokeWidth = _G.flukeWidth)
        ..drawPath(flick == 0 ? _G.dorsal : _G.dorsalAt(flick), stroke..strokeWidth = _G.dorsalWidth);
    } else if (outline > 0) {
      _trace(canvas, stroke);
    }
    if (eye > 0) {
      final r = _G.eye.radius * eye;
      canvas.drawOval(
        Rect.fromCenter(center: _G.eye.center, width: r * 2, height: r * 2 * (1 - 0.83 * blink)),
        Paint()..color = color.withValues(alpha: color.a * _G.eye.alpha),
      );
    }
    if (sprout > 0) {
      canvas
        ..save()
        ..translate(_G.spoutBase.dx, _G.spoutBase.dy)
        ..rotate((1 - sprout) * 0.6)
        ..scale(sprout)
        ..translate(-_G.spoutBase.dx, -_G.spoutBase.dy)
        ..drawPath(_G.spout, stroke..strokeWidth = _G.spoutWidth)
        ..restore();
    }
    _droplet(canvas, color, _G.drop, drop, const Offset(62, 30));
    _droplet(canvas, color, _G.mist, mist, const Offset(56.5, 26));
    canvas.restore();
  }

  // Follow the belly to the left fluke, then cross to the right fluke and
  // follow the back in reverse, finishing inside the spiral. Measure once.
  static final _lines = [
    (_G.ventral.computeMetrics().first, _G.ventralWidth, false),
    (_G.fluke.computeMetrics().first, _G.flukeWidth, false),
    (_G.dorsal.computeMetrics().first, _G.dorsalWidth, true),
  ];
  static final _length = _lines.fold(0.0, (n, line) => n + line.$1.length);

  void _trace(Canvas canvas, Paint stroke) {
    var left = outline * _length;
    for (final (line, width, reverse) in _lines) {
      if (left <= 0) break;
      final n = math.min(left, line.length);
      final start = reverse ? line.length - n : 0.0;
      canvas.drawPath(line.extractPath(start, start + n), stroke..strokeWidth = width);
      left -= n;
    }
  }

  static void _droplet(
    Canvas canvas,
    Color color,
    ({Offset center, double radius, double alpha}) dot,
    double t,
    Offset origin,
  ) {
    if (t <= 0) return;
    final position = Offset.lerp(origin, dot.center, t)!;
    canvas.drawCircle(
      position,
      dot.radius * math.min(1.0, t * 1.6),
      Paint()..color = color.withValues(alpha: color.a * dot.alpha),
    );
  }
}
