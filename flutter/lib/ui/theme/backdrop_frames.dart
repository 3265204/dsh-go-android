part of './backdrop.dart';

/// Renders a playing [BackdropLive] animation filling its parent (nothing until a frame is ready).
class BackdropLiveView extends StatelessWidget {
  const BackdropLiveView({super.key, required this.live});

  final BackdropLive live;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.infinite,
    painter: _LiveOnlyPainter(live, MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0),
  );
}

class _LiveOnlyPainter extends CustomPainter {
  _LiveOnlyPainter(this.live, this.pixelRatio) : super(repaint: live.frames);

  final BackdropLive live;
  final double pixelRatio;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = live.frames.value;
    if (frame == null || size.isEmpty) return;
    _BackdropPainter.paintLive(canvas, size, live, frame, pixelRatio: pixelRatio);
  }

  @override
  bool shouldRepaint(_LiveOnlyPainter old) => old.live != live || old.pixelRatio != pixelRatio;
}

/// [video] laid over a page [area] large, as the bake lays its still: the screen-shaped part of
/// its window covers the page, blurred, the page's gradient under it and [BackdropVideo.tone] of
/// it over it. Nothing until the clip's first frame is on the texture.
class _ClipLayer extends StatelessWidget {
  const _ClipLayer({required this.video, required this.area, this.region});

  final BackdropVideo video;
  final Size area;

  /// Optional sub-rect within [area] to render and blur (used by [_VideoBand]
  /// to avoid blurring offscreen pixels of a narrow top/bottom veil strip).
  final Rect? region;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: video.clip,
    builder: (context, _) {
      final id = video.clip.texture;
      final target = region ?? (Offset.zero & area);
      if (id == null || area.isEmpty || video.size.isEmpty || target.isEmpty) return const SizedBox.shrink();
      final w = video.size.width, h = video.size.height;
      final shown = Rect.fromLTRB(
        video.window.left * w,
        video.window.top * h,
        video.window.right * w,
        video.window.bottom * h,
      );
      final window = _BackdropPainter._cover(shown.size, area, 0).shift(shown.topLeft);
      final scale = area.width / window.width;
      final tTop = (target.top / area.height).clamp(0.0, 1.0);
      final tBottom = (target.bottom / area.height).clamp(0.0, 1.0);
      final veilTop = Color.lerp(video.veilTop, video.veilBottom, tTop)!;
      final veilBottom = Color.lerp(video.veilTop, video.veilBottom, tBottom)!;
      Color toned(Color c) => c.withValues(alpha: c.a * video.tone);
      // Clip the oversized video frame to [target] before blurring so zoomed,
      // landscape, or narrow veil clips never filter offscreen pixels; clamp at
      // the edges to keep the border opaque.
      Widget videoFrame = ClipRect(
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              left: -window.left * scale - target.left,
              top: -window.top * scale - target.top,
              width: w * scale,
              height: h * scale,
              child: RotatedBox(
                quarterTurns: video.clip.quarterTurns,
                child: Texture(textureId: id, filterQuality: FilterQuality.medium),
              ),
            ),
          ],
        ),
      );
      if (video.sigma > 0) {
        final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
        videoFrame = ImageFiltered(
          imageFilter: WallpaperBake.blurFilter(video.sigma, dpr, tileMode: ui.TileMode.clamp),
          child: videoFrame,
        );
      }
      return ClipRect(
        child: Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.hardEdge,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [veilTop, veilBottom],
                ),
              ),
            ),
            videoFrame,
            if (video.tone > 0)
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [toned(veilTop), toned(veilBottom)],
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

/// A moving [BackdropPicture]: the frame up now, and what the bake did to its still (the
/// framing, the blur, the tone), done to each frame as it is painted. Painted by the backdrop's
/// own painter, so a [BackdropVeil] over it moves with it.
@immutable
class BackdropLive {
  const BackdropLive({
    required this.frames,
    required this.window,
    required this.veilTop,
    required this.veilBottom,
    this.sigma = 0,
    this.tone = 0,
  });

  /// The frame to paint; a new one only repaints.
  final ValueListenable<ui.Image?> frames;

  /// The part of a frame the screen shows, in fractions of the frame.
  final Rect window;

  /// The page's gradient: under a see-through frame, and [tone] (0–1) of it over every frame.
  final Color veilTop;
  final Color veilBottom;
  final double tone;

  /// The blur's σ, in dp.
  final double sigma;

  @override
  bool operator ==(Object other) =>
      other is BackdropLive &&
      other.frames == frames &&
      other.window == window &&
      other.veilTop == veilTop &&
      other.veilBottom == veilBottom &&
      other.sigma == sigma &&
      other.tone == tone;

  @override
  int get hashCode => Object.hash(frames, window, veilTop, veilBottom, sigma, tone);
}

/// What a theme pack adds to the page's gradient: where the glows sit, a texture, a picture of
/// its own. Null when the theme has none of these, and the page paints as it always has.
@immutable
class _PackLook {
  const _PackLook({
    required this.glow,
    required this.gradient,
    required this.pattern,
    required this.ink,
    required this.pitch,
    required this.pixelRatio,
    this.source,
    this.soften,
    this.picture,
    this.imageOpacity = 0,
    this.imageBlur = 0,
    this.imageAlign = ThemeBackdropAlign.center,
    this.imageRepeat = false,
  });

  final ThemeGlowLayout glow;
  final ThemeBackdropGradient gradient;
  final ThemeBackdropPattern pattern;

  /// The texture's colour, its opacity included.
  final Color ink;

  /// The texture's period (a grain's size), in dp.
  final double pitch;
  final double pixelRatio;

  /// The pack's picture: the file, how a blurred still of it is softened for the page (null:
  /// it isn't blurred), and what a page has of it to paint (null until [showing]).
  final FrameSource? source;
  final _Soften? soften;
  final _PackShown? picture;
  final double imageOpacity;

  /// σ, in dp.
  final double imageBlur;
  final ThemeBackdropAlign imageAlign;

  /// Tiled from the page's corner, a pixel of it a dp; else it covers the page.
  final bool imageRepeat;

  /// What [_packFramesProvider] is asked for.
  (FrameSource, _Soften?)? get key => source == null ? null : (source!, soften);

  /// A pack's picture is decoded for at most this many pixels per dp, this long a side (a tile
  /// longer than that is drawn that much smaller).
  static const _imageDensity = 2.0;
  static const _imageSide = 2048;

  /// Decode sizes move in steps this large, so dragging a window's edge isn't a decode a frame.
  static const _imageStep = 256;

  static _PackLook? of(BuildContext context) {
    final style = DshThemeStyle.of(context);
    final pack = style.pack;
    if (pack == null) return null;
    final s = pack.surfaces;
    final file = s.backdropImage;
    final folder = pack.folderPath;
    final pictured = file != null && folder != null && s.backdropOpacity > 0;
    if (!pictured &&
        s.pattern == ThemeBackdropPattern.none &&
        s.glowLayout == ThemeGlowLayout.corners &&
        s.backdropGradient == ThemeBackdropGradient.vertical) {
      return null;
    }
    final theme = Theme.of(context);
    final tokens = theme.brightness == Brightness.dark ? pack.palette.dark : pack.palette.light;
    final ink = tokens.patternInk == null ? theme.colorScheme.onSurface : Color(tokens.patternInk!);
    final pixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
    FrameSource? source;
    _Soften? soften;
    if (pictured) {
      final size = MediaQuery.sizeOf(context);
      final k = math.min(pixelRatio, _imageDensity);
      int step(double px) => (px / _imageStep).ceil() * _imageStep;
      source = FrameSource(
        path: '$folder/$file',
        // A tile keeps its own pixels.
        coverWidth: s.backdropRepeat ? _imageSide : step(size.width * k),
        coverHeight: s.backdropRepeat ? _imageSide : step(size.height * k),
        maxSide: _imageSide,
        loop:
            s.backdropAnimate &&
            !(MediaQuery.maybeDisableAnimationsOf(context) ?? false) &&
            !(MediaQuery.maybeHighContrastOf(context) ?? false),
        revision: style.assetRevision,
      );
      if (s.backdropBlur > 0 && !size.isEmpty) {
        soften = _Soften(
          page: size,
          density: WallpaperBake.densityAt(k, s.backdropBlur),
          sigma: s.backdropBlur,
          align: s.backdropAlign,
          repeat: s.backdropRepeat,
        );
      }
    }
    return _PackLook(
      glow: s.glowLayout,
      gradient: s.backdropGradient,
      pattern: s.pattern,
      ink: ink.withValues(alpha: ink.a * s.patternOpacity),
      pitch:
          s.patternScale *
          switch (s.pattern) {
            ThemeBackdropPattern.lines => 28,
            ThemeBackdropPattern.diagonal => 16,
            ThemeBackdropPattern.grain => 0.5,
            ThemeBackdropPattern.waves => 32,
            _ => 24,
          },
      pixelRatio: pixelRatio,
      source: source,
      soften: soften,
      imageOpacity: s.backdropOpacity,
      imageBlur: s.backdropBlur,
      imageAlign: s.backdropAlign,
      imageRepeat: s.backdropRepeat,
    );
  }

  /// This with [picture] as what a page has of its picture.
  _PackLook showing(_PackShown picture) => _PackLook(
    glow: glow,
    gradient: gradient,
    pattern: pattern,
    ink: ink,
    pitch: pitch,
    pixelRatio: pixelRatio,
    source: source,
    soften: soften,
    picture: picture,
    imageOpacity: imageOpacity,
    imageBlur: imageBlur,
    imageAlign: imageAlign,
    imageRepeat: imageRepeat,
  );

  @override
  bool operator ==(Object other) =>
      other is _PackLook &&
      other.glow == glow &&
      other.gradient == gradient &&
      other.pattern == pattern &&
      other.ink == ink &&
      other.pitch == pitch &&
      other.pixelRatio == pixelRatio &&
      other.source == source &&
      other.soften == soften &&
      other.picture == picture &&
      other.imageOpacity == imageOpacity &&
      other.imageBlur == imageBlur &&
      other.imageAlign == imageAlign &&
      other.imageRepeat == imageRepeat;

  @override
  int get hashCode => Object.hash(
    glow,
    gradient,
    pattern,
    ink,
    pitch,
    pixelRatio,
    source,
    soften,
    picture,
    imageOpacity,
    imageBlur,
    imageAlign,
    imageRepeat,
  );
}

/// How a blurred still of a pack's picture is softened for a page: the page (dp), the pixels a
/// dp it is done at, and what the painter would otherwise do to the picture every time.
@immutable
class _Soften {
  const _Soften({
    required this.page,
    required this.density,
    required this.sigma,
    required this.align,
    required this.repeat,
  });

  final Size page;
  final double density;

  /// σ, in dp.
  final double sigma;
  final ThemeBackdropAlign align;
  final bool repeat;

  @override
  bool operator ==(Object other) =>
      other is _Soften &&
      other.page == page &&
      other.density == density &&
      other.sigma == sigma &&
      other.align == align &&
      other.repeat == repeat;

  @override
  int get hashCode => Object.hash(page, density, sigma, align, repeat);
}

/// A pack's picture ready to paint: its frames as they come, or, for a still that is blurred,
/// the page's worth of it softened once ([soft]). A blur left to the painter is worked out
/// again on every frame the page is drawn, whether or not anything moved.
class _PackFrames extends ChangeNotifier implements ValueListenable<ui.Image?> {
  _PackFrames(this._frames, this._soften) {
    _frames.addListener(_changed);
    _changed();
  }

  final FrameLoop _frames;
  final _Soften? _soften;

  /// The softened page; this owns it.
  ui.Image? _soft;
  bool _softening = false;
  bool _disposed = false;

  /// Whether [value] is the softened page rather than a frame.
  bool get soft => _soft != null;

  /// No other frame is coming (a still).
  bool get still => _frames.settled;

  /// The picture can't be read.
  bool get broken => _frames.settled && _frames.value == null;

  @override
  ui.Image? get value => _soft ?? (_softening ? null : _frames.value);

  void _changed() {
    final frame = _frames.value;
    final how = _soften;
    if (how != null && frame != null && _frames.settled && _soft == null) {
      if (!_softening) unawaited(_bake(frame, how));
      return;
    }
    notifyListeners();
  }

  Future<void> _bake(ui.Image frame, _Soften how) async {
    _softening = true;
    final width = math.max(1, (how.page.width * how.density).round());
    final height = math.max(1, (how.page.height * how.density).round());
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(width / how.page.width, height / how.page.height);
    _BackdropPainter.paintPicture(
      canvas,
      Offset.zero & how.page,
      frame,
      sigma: how.sigma,
      align: how.align,
      repeat: how.repeat,
    );
    final recording = recorder.endRecording();
    ui.Image? image;
    try {
      image = await recording.toImage(width, height);
    } catch (error) {
      // The frame itself is painted then, blurred as it goes.
      debugPrint('backdrop: softening failed: $error');
    } finally {
      recording.dispose();
    }
    _softening = false;
    if (_disposed) {
      image?.dispose();
      return;
    }
    _soft = image;
    if (image != null) AppBackdrop.softened++;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _frames.removeListener(_changed);
    _soft?.dispose();
    _soft = null;
    super.dispose();
  }
}

/// A pack's picture for every page that shows it at one size: one decoder, one softened still.
final _packFramesProvider = Provider.autoDispose.family<_PackFrames, (FrameSource, _Soften?)>((ref, key) {
  final frames = _PackFrames(ref.watch(pictureFramesProvider(key.$1)), key.$2);
  ref.onDispose(frames.dispose);
  return frames;
});

/// A pack's picture as one page shows it: what [_packFramesProvider] has of it, and until that
/// has something (another decode size, the page uncovered again) the picture last shown here.
class _PackShown extends ChangeNotifier {
  (FrameSource, _Soften?)? _key;
  ProviderContainer? _container;
  ProviderSubscription<_PackFrames>? _subscription;
  _PackFrames? _frames;
  bool _watched = true;

  /// The decoder was let go while nobody watches; it comes back when someone does.
  bool _rested = false;

  /// This page's own handle on the picture it last showed, while [_frames] has none.
  ui.Image? _held;
  bool _heldSoft = false;

  /// The picture to paint now.
  ui.Image? get image => _frames?.value ?? _held;

  /// Whether [image] is the page already softened rather than a frame.
  bool get soft => _frames?.value != null ? _frames!.soft : _heldSoft;

  /// Shows [key]'s picture out of [container]; either null (no picture, no providers): nothing.
  /// Not [watched] (the page is covered), a still stays, and an animation's decoder is let go
  /// with its frame left up.
  void show((FrameSource, _Soften?)? key, ProviderContainer? container, {required bool watched}) {
    if (key == null || container == null) {
      if (_key == null) return;
      _close();
      _release();
      _key = null;
      _container = null;
      notifyListeners();
      return;
    }
    var changed = false;
    if (key != _key || !identical(container, _container)) {
      // The same file at another size or revision: what is up stays until that one is in.
      key.$1.path == _key?.$1.path ? _hold() : _release();
      _close();
      _key = key;
      _container = container;
      _rested = false;
      changed = true;
    }
    _watched = watched;
    if (_subscription == null && (watched || !_rested)) {
      final subscription = _subscription = container.listen(_packFramesProvider(key), (_, _) {});
      _frames = subscription.read()..addListener(_changed);
      _rested = false;
      changed = true;
    }
    _settle();
    if (changed) notifyListeners();
  }

  /// With a picture in (or none coming) the one held meanwhile goes. A page nobody watches
  /// then lets a decoder at work go and holds on to its frame.
  void _settle() {
    final frames = _frames;
    if (frames == null) return;
    if (frames.value != null || frames.broken) _release();
    if (!_watched && frames.value != null && !frames.still) {
      _hold();
      _close();
      _rested = true;
    }
  }

  void _changed() {
    _settle();
    notifyListeners();
  }

  void _hold() {
    final frames = _frames;
    final up = frames?.value;
    if (up == null) return;
    final held = up.clone();
    _held?.dispose();
    _held = held;
    _heldSoft = frames!.soft;
  }

  void _release() {
    _held?.dispose();
    _held = null;
  }

  void _close() {
    _frames?.removeListener(_changed);
    _frames = null;
    _subscription?.close();
    _subscription = null;
  }

  @override
  void dispose() {
    _close();
    _release();
    super.dispose();
  }
}

