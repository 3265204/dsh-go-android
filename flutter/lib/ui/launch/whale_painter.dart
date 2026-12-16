import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../launch/custom_launch.dart';
import '../../launch/whale_motion.dart';
import '../../state/account/app_info.dart';
import '../shell/brand_glyph.g.dart';
import '../theme/theme.dart';

// The default launch screen, painted: the system icon contracts into a quiet Material You
// rounded tile, the whale-tail line is drawn left-to-right from a single cubic path, then the
// wordmark follows. Everything is drawn straight onto the canvas: no blur, no masks, no
// retained layers. The tile uses white + DeepSeek brand blue; the wordmark follows the theme.
//
// The timeline lives in lib/launch/whale_motion.dart.

typedef _W = WhaleMotion;

/// What the launch screen keeps between frames: its colours, the system's icon and the laid-out
/// wordmark. [dispose] when the launch screen goes.
class WhaleScene {
  WhaleScene({required this.dark, this.icon, TextStyle? text, ColorScheme? scheme})
    : colours = WhaleColours.from(scheme, dark: dark) {
    final style = (text ?? const TextStyle()).merge(AppType.wordmark(size: _W.wordmarkSize, color: colours.wordmark));
    _style = style;
    _letters = [
      for (final ch in AppInfo.name.split(''))
        TextPainter(
          text: TextSpan(text: ch, style: style),
          textDirection: TextDirection.ltr,
          textScaler: TextScaler.noScaling,
        )..layout(),
    ];
  }

  final bool dark;

  /// The icon as the system's launch window drew it, or null when it drew none.
  final ui.Image? icon;

  final WhaleColours colours;
  late final TextStyle _style;
  late final List<TextPainter> _letters;

  /// The whale-tail is one open path; extracting its prefix gives the continuous draw-on.
  late final ui.PathMetric _tail = BrandGlyph.body.computeMetrics().first;

  double get _spacing => _style.letterSpacing ?? 0;

  double get wordmarkWidth {
    var width = 0.0;
    for (final letter in _letters) {
      width += letter.width;
    }
    return width - _spacing;
  }

  void dispose() {
    for (final letter in _letters) {
      letter.dispose();
    }
  }
}

/// The launch at [progress] (0 → 1 over [WhaleMotion.total]), with the stage centred on
/// [cover] (the system icon square on screen).
class WhalePainter extends CustomPainter {
  WhalePainter({required this.scene, required this.cover, required this.progress}) : super(repaint: progress);

  final WhaleScene scene;
  final Rect cover;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final t = WhaleMotion.total.inMilliseconds * progress.value;
    final sc = math.min(cover.width / WhaleMotion.icon, size.height / 620);
    final viewWidth = cover.width / sc;
    canvas
      ..save()
      ..translate(cover.center.dx, cover.center.dy)
      ..scale(sc)
      ..translate(-_W.cx, -_W.cy);

    final m = _W.settleCurve.transform(_span(t, _W.morph));
    final center = Offset.lerp(const Offset(_W.cx, _W.cy), _W.restCenter, m)!;
    final side = _lerp(_W.icon, _W.restSide, m);
    final radius = _lerp(_W.icon * 0.22, _W.restSide * _W.restCorner, m);
    final rect = Rect.fromCenter(center: center, width: side, height: side);

    // The tonal tile: starts at the system icon's plate and settles onto the rounded square.
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(math.min(radius, side / 2))),
      Paint()..color = scene.colours.container,
    );

    // The system icon screenshot fades over the matching first frame: no visible seam.
    final icon = scene.icon;
    if (icon != null) {
      final alpha = 1 - _smooth(_span(t, _W.iconOut));
      if (alpha > 0.001) {
        canvas.drawImageRect(
          icon,
          Rect.fromLTWH(0, 0, icon.width.toDouble(), icon.height.toDouble()),
          Rect.fromCenter(center: const Offset(_W.cx, _W.cy), width: _W.icon, height: _W.icon),
          Paint()
            ..filterQuality = FilterQuality.medium
            ..color = Color.fromRGBO(255, 255, 255, alpha),
        );
      }
    }

    // One continuous stroke, left to right. The path is kept in the 108 grid so it stays
    // identical to the launcher's monochrome vector layer.
    final draw = _W.drawCurve.transform(_span(t, _W.draw));
    if (draw > 0.0001) {
      final tail = draw >= 0.999
          ? BrandGlyph.body
          : scene._tail.extractPath(0, scene._tail.length * draw, startWithMoveTo: true);
      final unit = _lerp(viewWidth, _W.restSide, m) / _W.iconGrid;
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..scale(unit)
        ..translate(-54, -54)
        ..drawPath(
          tail,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = BrandGlyph.strokeWidth
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..color = scene.colours.mark,
        )
        ..restore();
    }

    _wordmark(canvas, t);
    canvas.restore();
  }

  void _wordmark(Canvas canvas, double t) {
    var x = _W.cx - scene.wordmarkWidth / 2;
    for (var i = 0; i < scene._letters.length; i++) {
      final letter = scene._letters[i];
      final start = _W.letters + i * _W.letterGap;
      final u = _W.enterCurve.transform(_span(t, (start, start + _W.letterDuration)));
      if (u > 0.001) {
        final at = Offset(x, _W.wordmarkTop + (1 - u) * _W.letterRise);
        if (u >= 0.999) {
          letter.paint(canvas, at);
        } else {
          final bounds = Rect.fromLTWH(at.dx - 2, at.dy - 2, letter.width + 4, letter.height + 4);
          canvas.saveLayer(bounds, Paint()..color = Color.fromRGBO(255, 255, 255, u));
          letter.paint(canvas, at);
          canvas.restore();
        }
      }
      x += letter.width + scene._spacing;
    }
  }

  @override
  bool shouldRepaint(WhalePainter old) => old.scene != scene || old.cover != cover || old.progress != progress;
}

/// The launch screen's Material You tones, for the system's light or dark launch window.
class WhaleColours {
  const WhaleColours({required this.container, required this.mark, required this.wordmark});

  /// Tonal tile that carries the whale-tail draw-on.
  final Color container;

  /// The whale-tail stroke.
  final Color mark;

  /// The wordmark below the mark.
  final Color wordmark;

  /// Build from the app's Material You scheme when one is available (wallpaper-derived in the
  /// default appearance), otherwise use the matching light/dark fallback.
  factory WhaleColours.from(ColorScheme? scheme, {required bool dark}) {
    return WhaleColours(
      container: iconWhite,
      mark: deepSeekBlue,
      wordmark: scheme?.onSurface ?? (dark ? LaunchColors.paper : LaunchColors.ink),
    );
  }

  /// Launcher and splash brand colours: pure white plate + DeepSeek's #4D6BFE brand blue.
  static const iconWhite = Color(0xFFFFFFFF);
  static const deepSeekBlue = Color(0xFF4D6BFE);

  static const light = WhaleColours(container: iconWhite, mark: deepSeekBlue, wordmark: LaunchColors.ink);

  static const dark = WhaleColours(container: iconWhite, mark: deepSeekBlue, wordmark: LaunchColors.paper);
}

double _span(double t, (double, double) range) => ((t - range.$1) / (range.$2 - range.$1)).clamp(0.0, 1.0);

double _smooth(double t) => t * t * (3 - 2 * t);

double _lerp(double a, double b, double t) => a + (b - a) * t;
