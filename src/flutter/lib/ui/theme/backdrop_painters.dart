part of './backdrop.dart';

/// The tiles the textures are filled with: white on clear, a period (or a patch of grain)
/// each, tinted as they are drawn so a theme fading between two inks makes no new ones. Made
/// where one is first painted, once per texture, period and screen density, so a texture is
/// there on the page's first frame.
abstract final class _PatternTiles {
  /// Least recently painted first. A tile goes with its shader (the grain's patch stays).
  static final _shaders = <(ThemeBackdropPattern, int, int), (ui.Shader, ui.Image?)>{};

  /// Past this many (someone dragging a scale slider) the one painted longest ago goes.
  static const _most = 32;

  /// A side of the grain's patch, in grains.
  static const _grainSide = 128;

  /// The grain's patch: the same at every grain size, so made once and kept.
  static ui.Image? _grainPatch;

  /// The fill for [pattern] at [period] device pixels a period (a grain), on a screen of
  /// [pixelRatio].
  static ui.Shader shader(ThemeBackdropPattern pattern, int period, double pixelRatio) {
    final key = (pattern, period, (pixelRatio * 100).round());
    var entry = _shaders.remove(key);
    if (entry == null) {
      if (_shaders.length >= _most) {
        final (shader, tile) = _shaders.remove(_shaders.keys.first)!;
        shader.dispose();
        tile?.dispose();
      }
      final grain = pattern == ThemeBackdropPattern.grain;
      final tile = grain ? (_grainPatch ??= _grain()) : _tile(pattern, period, pixelRatio);
      // Whole device pixels, from the page's corner: tiles meet without a seam, and a band of
      // the page repainted elsewhere lands on the same pixels.
      final k = (grain ? period : 1) / pixelRatio;
      final shader = ImageShader(
        tile,
        TileMode.repeated,
        TileMode.repeated,
        Matrix4.diagonal3Values(k, k, 1).storage,
        filterQuality: grain ? FilterQuality.none : FilterQuality.low,
      );
      entry = (shader, grain ? null : tile);
    }
    // Back in at the end: the one just painted.
    _shaders[key] = entry;
    return entry.$1;
  }

  static ui.Image _tile(ThemeBackdropPattern pattern, int period, double pixelRatio) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final p = period.toDouble();
    final white = Paint()..color = const Color(0xFFFFFFFF);
    // Hairlines: half a dp, on whole pixels.
    final hair = math.max(1, (0.5 * pixelRatio).round()).toDouble();
    var width = period;
    switch (pattern) {
      case ThemeBackdropPattern.dots:
        canvas.drawCircle(Offset(p / 2, p / 2), pixelRatio, white);
      case ThemeBackdropPattern.grid:
        canvas
          ..drawRect(Rect.fromLTWH(0, 0, p, hair), white)
          ..drawRect(Rect.fromLTWH(0, 0, hair, p), white);
      case ThemeBackdropPattern.lines:
        width = 8;
        canvas.drawRect(Rect.fromLTWH(0, p - hair, 8, hair), white);
      case ThemeBackdropPattern.diagonal:
        final stroke = white..strokeWidth = math.max(1, 0.75 * pixelRatio);
        // x + y = 0, p, 2p: the stripe and the two corners its neighbours cross.
        for (var k = 0; k <= 2; k++) {
          canvas.drawLine(Offset(k * p + hair, -hair), Offset(-hair, k * p + hair), stroke);
        }
      case ThemeBackdropPattern.cross:
        final arm = math.min(p * 0.28, math.max(2.0, 2.5 * pixelRatio));
        final c = p / 2;
        canvas
          ..drawRect(Rect.fromCenter(center: Offset(c, c), width: arm * 2, height: hair), white)
          ..drawRect(Rect.fromCenter(center: Offset(c, c), width: hair, height: arm * 2), white);
      case ThemeBackdropPattern.waves:
        // Seamless single-period sine wave: starts and ends at (0, p/2) and (p, p/2) with equal slope.
        final path = Path();
        final amp = p * 0.16;
        const steps = 24;
        for (var i = 0; i <= steps; i++) {
          final t = i / steps;
          final x = t * p;
          final y = p * 0.5 + amp * math.sin(t * math.pi * 2);
          if (i == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xFFFFFFFF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1, 0.85 * pixelRatio)
            ..strokeCap = StrokeCap.round,
        );
      case ThemeBackdropPattern.grain || ThemeBackdropPattern.none:
        break;
    }
    return _image(recorder, width, period);
  }

  static ui.Image _grain() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()
      ..blendMode = BlendMode.src
      ..isAntiAlias = false;
    // xorshift32 from a fixed seed: the same grain on every device, every run, every frame.
    var x = 0x2545F491;
    for (var i = 0; i < _grainSide * _grainSide; i++) {
      x ^= (x << 13) & 0xFFFFFFFF;
      x ^= x >> 17;
      x ^= (x << 5) & 0xFFFFFFFF;
      // A grain a pixel: white at that alpha.
      paint.color = Color.fromARGB(x & 0xFF, 255, 255, 255);
      canvas.drawRect(Rect.fromLTWH((i % _grainSide).toDouble(), (i ~/ _grainSide).toDouble(), 1, 1), paint);
    }
    return _image(recorder, _grainSide, _grainSide);
  }

  /// What [recorder] drew, there for the frame being painted: an image made off the frame
  /// lands a few frames late, and the texture with it.
  static ui.Image _image(ui.PictureRecorder recorder, int width, int height) {
    final picture = recorder.endRecording();
    try {
      return picture.toImageSync(width, height);
    } finally {
      picture.dispose();
    }
  }
}

/// Linearly maps a 0..1 [ValueListenable] onto [begin]..[end] without allocating state.
class _LerpDoubleListenable implements ValueListenable<double> {
  const _LerpDoubleListenable(this.source, this.begin, this.end);

  final ValueListenable<double> source;
  final double begin;
  final double end;

  @override
  double get value => begin + (end - begin) * source.value;

  @override
  void addListener(VoidCallback listener) => source.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => source.removeListener(listener);

  @override
  bool operator ==(Object other) =>
      other is _LerpDoubleListenable && other.source == source && other.begin == begin && other.end == end;

  @override
  int get hashCode => Object.hash(source, begin, end);
}

/// A fixed height for [BackdropVeil.top].
class _FixedHeight implements ValueListenable<double> {
  const _FixedHeight(this.value);

  @override
  final double value;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}

  @override
  bool operator ==(Object other) => other is _FixedHeight && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// [BackdropVeil] 的一条:底部实心,往上缓缓淡出(顶部版反过来)。
class _VeilPainter extends CustomPainter {
  _VeilPainter({required this.solidHeight, required this.feather, required this.backdrop, this.fromTop = false})
    : super(repaint: _repaintOf(solidHeight, feather, backdrop.signals));

  static Listenable _repaintOf(ValueListenable<double> solidHeight, ValueListenable<double> feather, Listenable? bg) {
    final dynamicFeather = feather is! _FixedHeight;
    if (!dynamicFeather && bg == null) return solidHeight;
    return Listenable.merge([solidHeight, if (dynamicFeather) feather, ?bg]);
  }

  final ValueListenable<double> solidHeight;
  final ValueListenable<double> feather;
  final _BackdropPainter backdrop;
  final bool fromTop;

  /// Transparent cushion beyond the feathered edge so Impeller's rounded-out
  /// `saveLayer` boundary never coincides with the `dstIn` gradient edge.
  static const edgeCushion = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    final f = feather.value;
    final band = (solidHeight.value + f).clamp(0.0, size.height);
    if (band <= 0) return;
    final rect = fromTop
        ? Rect.fromLTWH(0, 0, size.width, band)
        : Rect.fromLTWH(0, size.height - band, size.width, band);
    final flat = backdrop.flatColor;
    final ink = flat ?? Colors.black;
    final fade = (f / band).clamp(0.0, 1.0);
    // Eased ramp: a linear one reads as a crease at both ends.
    final samples = f > 16 ? 16 : 8;
    final stops = <double>[];
    final colors = <Color>[];
    if (fromTop) {
      stops.add(0);
      colors.add(ink);
    }
    for (var i = 0; i <= samples; i++) {
      final t = i / samples;
      stops.add(fromTop ? 1 - fade + fade * t : fade * t);
      final alpha = Curves.easeInOutCubic.transform(t);
      colors.add(ink.withValues(alpha: fromTop ? 1 - alpha : alpha));
    }
    if (!fromTop) {
      stops.add(1);
      colors.add(ink);
    }

    final gradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: colors,
      stops: stops,
    ).createShader(rect);
    // An opaque flat page needs just the feather itself, not an offscreen
    // copy of the background followed by a dstIn pass.
    if (flat != null) {
      canvas.drawRect(rect, Paint()..shader = gradient);
      return;
    }
    canvas.saveLayer(rect, Paint());
    if (f <= 0) canvas.clipRect(rect);
    // Paint only the veil band of the backdrop so live animated blurs filter the strip, not the whole screen.
    backdrop.paintRegion(canvas, size, rect);
    // Cover the entire subpass (including any rounded-out fractional edge) with
    // the clamped gradient anchored to [rect] so every pixel beyond the feather
    // boundary multiplies strictly to alpha == 0 while keeping [saveLayer] at
    // [rect]'s exact origin (preserving dither phase).
    canvas.drawPaint(
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = gradient,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_VeilPainter old) =>
      old.solidHeight != solidHeight ||
      old.feather != feather ||
      old.fromTop != fromTop ||
      backdrop.shouldRepaint(old.backdrop);
}

class _BackdropPainter extends CustomPainter {
  factory _BackdropPainter({
    required Color top,
    required Color bottom,
    Color? glowPrimary,
    Color? glowSecondary,
    Size? area,
    Offset origin = Offset.zero,
    BackdropPicture? picture,
    _PackLook? pack,
    double pixelRatio = 1.0,
  }) {
    // A cross-fade, a moving picture's next frame, the pack's picture landing or moving.
    final extra = <Listenable?>[picture?.live?.frames, pack?.picture].nonNulls.toList();
    final signals = extra.isEmpty ? picture?.fade : Listenable.merge([picture?.fade, ...extra]);
    return _BackdropPainter._(
      top,
      bottom,
      glowPrimary,
      glowSecondary,
      area,
      origin,
      picture,
      pack,
      pixelRatio,
      signals,
    );
  }

  _BackdropPainter._(
    this.top,
    this.bottom,
    this.glowPrimary,
    this.glowSecondary,
    this.area,
    this.origin,
    this.picture,
    this.pack,
    this.pixelRatio,
    this.signals,
  ) : super(repaint: signals);

  final Color top;
  final Color bottom;
  final Color? glowPrimary;
  final Color? glowSecondary;

  /// The whole backdrop's size when this paints only a band of it.
  final Size? area;

  /// Where the canvas sits inside [area] (a column of a split layout).
  final Offset origin;

  /// A picture in place of the gradient.
  final BackdropPicture? picture;

  /// What the theme pack adds to the gradient.
  final _PackLook? pack;

  /// Screen density used to downscale high-sigma live blurs to match baked density.
  final double pixelRatio;

  /// What this repaints on, for a [_VeilPainter] to repaint with it.
  final Listenable? signals;

  // Default Material You uses one solid colour and two invisible glows.
  Color? get flatColor {
    if (picture != null || pack != null || top != bottom || top.a != 1) return null;
    if ((glowPrimary?.a ?? 0) > 0 || (glowSecondary?.a ?? 0) > 0) return null;
    return top;
  }

  @override
  void paint(Canvas canvas, Size canvasSize) {
    if (flatColor case final color?) {
      canvas.drawRect(Offset.zero & canvasSize, Paint()..color = color);
    } else {
      paintRegion(canvas, canvasSize, null);
    }
  }

  /// Paints the backdrop, optionally restricting live blur work to [band] (in canvas coords).
  void paintRegion(Canvas canvas, Size canvasSize, Rect? band) {
    final size = area ?? canvasSize;
    final visible = band?.shift(origin).intersect(Offset.zero & size);
    if (visible != null && visible.isEmpty) return;
    if (area != null) {
      // Only the band: CustomPaint does not clip what is drawn outside it.
      canvas.save();
      canvas.clipRect(Offset.zero & canvasSize);
      canvas.translate(-origin.dx, -origin.dy);
    }
    final picture = this.picture;
    if (picture == null) {
      _gradient(canvas, size, region: visible);
    } else {
      final t = picture.fade.value;
      if (t < 1) _layer(canvas, size, picture.from, region: visible);
      if (t > 0) {
        final fading = t < 1;
        if (fading) {
          canvas.saveLayer(visible ?? (Offset.zero & size), Paint()..color = Color.fromRGBO(0, 0, 0, t));
        }
        final live = picture.live;
        final frame = live?.frames.value;
        if (frame == null) {
          _layer(canvas, size, picture.image, region: visible);
        } else {
          paintLive(canvas, size, live!, frame, region: visible, pixelRatio: pixelRatio);
        }
        if (fading) canvas.restore();
      }
    }
    if (area != null) canvas.restore();
  }

  void _layer(Canvas canvas, Size size, ui.Image? image, {Rect? region}) {
    if (image == null) {
      _gradient(canvas, size, region: region);
      return;
    }
    // Baked to the screen's shape; covers whatever else this is asked to fill.
    final w = image.width.toDouble();
    final h = image.height.toDouble();
    final scale = size.isEmpty ? 1.0 : (w / size.width < h / size.height ? w / size.width : h / size.height);
    final src = Rect.fromCenter(center: Offset(w / 2, h / 2), width: size.width * scale, height: size.height * scale);
    canvas.drawImageRect(image, src, Offset.zero & size, Paint()..filterQuality = FilterQuality.medium);
  }

  /// One frame of a moving picture, as the bake would have drawn it: the page's gradient under
  /// it, its window blurred, the tone over it. When [region] is given, crops blur input to
  /// [region] inflated by `3 * sigma` so narrow veils never blur the full screen.
  static void paintLive(
    Canvas canvas,
    Size size,
    BackdropLive live,
    ui.Image frame, {
    Rect? region,
    double pixelRatio = 1.0,
  }) {
    final rect = Offset.zero & size;
    final target = region == null ? rect : region.intersect(rect);
    if (target.isEmpty) return;
    final veil = ui.Gradient.linear(rect.topLeft, rect.bottomLeft, [live.veilTop, live.veilBottom]);
    canvas
      ..save()
      ..clipRect(target)
      ..drawRect(target, Paint()..shader = veil);
    final w = frame.width.toDouble();
    final h = frame.height.toDouble();
    // The screen's shape, like the bake; covers whatever else this is asked to fill.
    final shown = Rect.fromLTRB(
      live.window.left * w,
      live.window.top * h,
      live.window.right * w,
      live.window.bottom * h,
    );
    final window = _cover(shown.size, size, 0).shift(shown.topLeft);
    _fill(
      canvas,
      frame,
      window,
      size,
      live.sigma,
      Paint()..filterQuality = FilterQuality.medium,
      region: region == null ? null : target,
      pixelRatio: pixelRatio,
    );
    if (live.tone > 0) {
      canvas.drawRect(
        target,
        Paint()
          ..shader = veil
          ..color = Color.fromRGBO(0, 0, 0, live.tone),
      );
    }
    canvas.restore();
  }

  /// The largest part of a [picture] with the shape of [size]: centred across, and down it at
  /// [alignY] (-1 the top, 1 the bottom).
  static Rect _cover(Size picture, Size size, double alignY) {
    if (size.isEmpty) return Offset.zero & picture;
    final scale = math.min(picture.width / size.width, picture.height / size.height);
    final w = size.width * scale;
    final h = size.height * scale;
    return Rect.fromLTWH((picture.width - w) / 2, (picture.height - h) / 2 * (1 + alignY), w, h);
  }

  /// [window] of [image] over [size] (or cropped to [region]) with [paint], blurred to [sigma] (dp).
  static void _fill(
    Canvas canvas,
    ui.Image image,
    Rect window,
    Size size,
    double sigma,
    Paint paint, {
    Rect? region,
    double pixelRatio = 1.0,
  }) {
    final scale = size.width / window.width;
    final bounds = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    final target = region == null
        ? window
        : Rect.fromLTRB(
            window.left + region.left / scale,
            window.top + region.top / scale,
            window.left + region.right / scale,
            window.top + region.bottom / scale,
          );
    // Past the target edges the blur takes the picture itself, where there is more of it.
    final src = sigma > 0 ? target.inflate(3 * sigma / scale).intersect(bounds) : target.intersect(bounds);
    if (src.isEmpty) return;
    final dst = Rect.fromLTRB(
      (src.left - window.left) * scale,
      (src.top - window.top) * scale,
      (src.right - window.left) * scale,
      (src.bottom - window.top) * scale,
    );
    if (sigma > 0) paint.imageFilter = WallpaperBake.blurFilter(sigma, pixelRatio);
    canvas.drawImageRect(image, src, dst, paint);
  }

  void _gradient(Canvas canvas, Size size, {Rect? region}) {
    final rect = Offset.zero & size;
    final pack = this.pack;
    final gradient = switch (pack?.gradient ?? ThemeBackdropGradient.vertical) {
      ThemeBackdropGradient.vertical => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [top, bottom],
      ),
      ThemeBackdropGradient.diagonal => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [top, bottom],
      ),
      ThemeBackdropGradient.horizontal => LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [top, bottom],
      ),
      ThemeBackdropGradient.radial => RadialGradient(
        center: const Alignment(0, -0.35),
        radius: 1.15,
        colors: [top, bottom],
      ),
    };
    canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));
    final longest = size.longestSide;
    final layout = pack?.glow ?? ThemeGlowLayout.corners;
    if (glowPrimary case final color?) {
      final (center, radius) = switch (layout) {
        ThemeGlowLayout.corners || ThemeGlowLayout.top => (Offset(size.width * 0.92, 0), 0.62),
        ThemeGlowLayout.bottom => (Offset(size.width * 0.92, size.height), 0.62),
        ThemeGlowLayout.center => (Offset(size.width * 0.5, size.height * 0.22), 0.7),
      };
      _glow(canvas, center, longest * radius, color);
    }
    if (glowSecondary case final color?) {
      final center = switch (layout) {
        ThemeGlowLayout.corners || ThemeGlowLayout.bottom => Offset(0, size.height),
        ThemeGlowLayout.top => Offset.zero,
        ThemeGlowLayout.center => Offset(size.width * 0.5, size.height),
      };
      _glow(canvas, center, longest * 0.55, color);
    }
    if (pack == null) return;
    final shown = pack.picture;
    if (shown?.image case final image?) {
      final opacity = pack.imageOpacity.clamp(0.0, 1.0);
      if (shown!.soft) {
        _softened(canvas, rect, pack, image, opacity);
      } else {
        paintPicture(
          canvas,
          rect,
          image,
          sigma: pack.imageBlur,
          align: pack.imageAlign,
          repeat: pack.imageRepeat,
          opacity: opacity,
          region: region,
          pixelRatio: pixelRatio,
        );
      }
    }
    if (pack.pattern != ThemeBackdropPattern.none) _pattern(canvas, rect, pack);
  }

  void _glow(Canvas canvas, Offset center, double radius, Color color) {
    final bounds = Rect.fromCircle(center: center, radius: radius);
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
          stops: const [0, 1],
        ).createShader(bounds),
    );
  }

  /// A pack's own picture over [page]: covering it (what doesn't fit cut off at [align]), or
  /// tiled from its corner, a pixel of the picture a dp. Blurred to [sigma] (dp) as it is drawn.
  static void paintPicture(
    Canvas canvas,
    Rect page,
    ui.Image image, {
    required double sigma,
    required ThemeBackdropAlign align,
    required bool repeat,
    double opacity = 1,
    Rect? region,
    double pixelRatio = 1.0,
  }) {
    final paint = Paint()
      ..color = Color.fromRGBO(0, 0, 0, opacity)
      ..filterQuality = FilterQuality.medium;
    final target = region == null ? page : region.intersect(page);
    if (target.isEmpty) return;
    canvas
      ..save()
      ..clipRect(target);
    if (repeat) {
      // In dp, so a tile is as large in the hand on every screen.
      final tiles = ImageShader(
        image,
        TileMode.repeated,
        TileMode.repeated,
        Matrix4.identity().storage,
        filterQuality: FilterQuality.medium,
      );
      paint.shader = tiles;
      if (sigma > 0) paint.imageFilter = WallpaperBake.blurFilter(sigma, pixelRatio);
      // Wider than the target, so the blur's own edge falls outside it.
      canvas.drawRect(target.inflate(3 * sigma), paint);
      // What was drawn keeps what it needs of it.
      tiles.dispose();
    } else {
      final window = _cover(Size(image.width.toDouble(), image.height.toDouble()), page.size, _alignY(align));
      _fill(
        canvas,
        image,
        window,
        page.size,
        sigma,
        paint,
        region: region == null ? null : target,
        pixelRatio: pixelRatio,
      );
    }
    canvas.restore();
  }

  static double _alignY(ThemeBackdropAlign align) => switch (align) {
    ThemeBackdropAlign.top => -1.0,
    ThemeBackdropAlign.center => 0.0,
    ThemeBackdropAlign.bottom => 1.0,
  };

  /// A still already softened for the page ([_PackFrames]), as it is. One made for a page of
  /// another shape (the window is being resized) covers this one, cut the same way.
  void _softened(Canvas canvas, Rect page, _PackLook pack, ui.Image image, double opacity) {
    final window = _cover(Size(image.width.toDouble(), image.height.toDouble()), page.size, _alignY(pack.imageAlign));
    final paint = Paint()
      ..color = Color.fromRGBO(0, 0, 0, opacity)
      ..filterQuality = FilterQuality.medium;
    canvas.drawImageRect(image, window, page, paint);
  }

  /// The pack's texture over all of that: one tile, repeated from the page's corner.
  void _pattern(Canvas canvas, Rect page, _PackLook pack) {
    final grain = pack.pattern == ThemeBackdropPattern.grain;
    final period = math.max(grain ? 1 : 4, (pack.pitch * pack.pixelRatio).round());
    canvas.drawRect(
      page,
      Paint()
        ..shader = _PatternTiles.shader(pack.pattern, period, pack.pixelRatio)
        ..colorFilter = ColorFilter.mode(pack.ink, BlendMode.srcIn),
    );
  }

  @override
  bool shouldRepaint(_BackdropPainter old) =>
      old.top != top ||
      old.bottom != bottom ||
      old.glowPrimary != glowPrimary ||
      old.glowSecondary != glowSecondary ||
      old.area != area ||
      old.origin != origin ||
      old.picture != picture ||
      old.pack != pack ||
      old.pixelRatio != pixelRatio;
}
