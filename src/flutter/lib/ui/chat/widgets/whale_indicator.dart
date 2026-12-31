import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../../performance/refresh_rate.dart';
import '../../shell/brand_glyph.g.dart';
import '../../shell/whale_art.dart';
import '../../theme/motion.dart';

/// Default line colour on a light or dark chat surface.
Color whaleColorFor(Brightness brightness) => brightness == Brightness.dark ? BrandGlyph.dark : BrandGlyph.light;

/// Greets once on a new chat. A running turn supplies a speed [level] to loop.
class WhaleIndicator extends StatefulWidget {
  const WhaleIndicator({super.key, required this.color, required this.height, this.level});

  final Color color;
  final double height;

  /// 0 for confirmation, 1 for tools, 2–4 for increasing output speed.
  final int? level;

  @override
  State<WhaleIndicator> createState() => _WhaleIndicatorState();
}

class _WhaleIndicatorState extends State<WhaleIndicator> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _phase = ValueNotifier(0.0);
  final _passive = PassiveMotionHandle();
  late double _rate = _target;
  Duration _last = Duration.zero;

  double get _target => switch (widget.level) {
    null => 1.35,
    0 => 0.65,
    1 => 1,
    2 => 1.5,
    3 => 2,
    _ => 2.6,
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(WhaleIndicator old) {
    super.didUpdateWidget(old);
    if (old.level != widget.level) _sync();
  }

  void _sync() {
    final reduced = AppMotion.reduced(context);
    final running = widget.level != null;
    final animate = !reduced && TickerMode.valuesOf(context).enabled && (running || _phase.value < 1);
    if (animate && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!animate) {
      _ticker.stop();
      if (reduced) _phase.value = running ? 0 : 1;
    }
    _passive.setActive(animate && running && widget.level! <= 1);
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds;
    _last = elapsed;
    if (dt <= 0) return;
    // Ease speed changes without restarting the stroke or blending frames.
    _rate += (_target - _rate) * (1 - math.exp(-dt / AppMotion.emphasized.inMicroseconds));
    final next = _phase.value + dt * _rate / AppMotion.breath.inMicroseconds;
    if (widget.level == null && next >= 1) {
      _phase.value = 1;
      _ticker.stop();
    } else {
      _phase.value = next % 1;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _phase.dispose();
    _passive.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(size: Size(widget.height * 1.25, widget.height), painter: _WhalePainter(_phase, widget.color)),
    ),
  );
}

class _WhalePainter extends CustomPainter {
  _WhalePainter(this.phase, this.color) : super(repaint: phase);

  final ValueNotifier<double> phase;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final t = phase.value;
    final pose = t == 0 || t == 1 ? const WhaleArt() : WhaleArt.swim(t);
    // Leave headroom for the droplet arc inside the strip's clipping rect.
    pose.paint(
      canvas,
      color,
      center: Offset(size.width / 2, size.height * 0.54),
      scale: size.height / (BrandGlyph.box.height + 12),
    );
  }

  @override
  bool shouldRepaint(_WhalePainter old) => old.phase != phase || old.color != color;
}
