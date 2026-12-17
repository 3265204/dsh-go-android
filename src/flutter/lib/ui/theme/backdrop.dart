import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../themes/theme_pack.dart';
import '../../wallpaper/clip_texture.dart';
import '../../wallpaper/wallpaper_frames.dart';
import '../../wallpaper/wallpaper_render.dart' show WallpaperBake;
import '../common/progressive_blur.dart';
import './backdrop_frame.dart';
import './motion.dart';
import './surfaces.dart';
import './theme_style.dart';

part 'backdrop_frames.dart';
part 'backdrop_veils.dart';
part 'backdrop_painters.dart';

// SPDX-FileCopyrightText: 2026 CikeSeven
// SPDX-License-Identifier: MIT
// See THIRD_PARTY_NOTICES.md.

/// 全屏页面背景:**竖向雾蓝渐变 + 两团极淡的光**。
///
/// - 底层:`backdropTop → backdropBottom` 竖向渐变(浅色彩度 ≤ 0.019)。
/// - 右上:主色光晕(跟随 accent)。左下:暮紫光晕。透明度都在 0.25–0.42,
///   画在大半径径向渐变里,肉眼只觉得"有点透亮",看不出是两个圆。
/// - 光晕的作用是给玻璃一点可"透"的颜色;纯平背景上的玻璃看起来只是白块。
///
/// **同一主题内所有页共用同一张背景**,
/// 切 tab 时背景不动,只有前景内容在变 —— 切换顺滑的关键。
///
/// 内部自带一个透明 `Material`:子树里的 `InkWell` 水波画在背景**之上**。
/// (若水波宿主是背景下面的 Scaffold,不透明的渐变会把水波整个盖住。)
///
/// 给了 [picture](自定义壁纸,lib/ui/wallpaper/wallpaper_backdrop.dart)就画那张
/// 预先烘好的图,不画渐变;子树里的 [BackdropVeil] 跟着画同一张图。
///
/// 主题包自己的背景(光晕位置、纹理、背景图)也都由同一个 painter 画,[BackdropVeil]
/// 的带子因此和它对得上;有壁纸时让给壁纸。
class AppBackdrop extends StatefulWidget {
  const AppBackdrop({super.key, required this.child, this.glow = true, this.picture});

  final Widget child;

  /// 是否画光晕。全屏 WebView、安装页等自带背景的场景可以关掉。
  final bool glow;

  /// A picture in place of the gradient; null: the gradient.
  final BackdropPicture? picture;

  /// How many blurred stills of a theme pack were softened for a page (tests).
  @visibleForTesting
  static int softened = 0;

  @override
  State<AppBackdrop> createState() => _AppBackdropState();
}

class _AppBackdropState extends State<AppBackdrop> {
  /// The theme pack's picture as this page shows it, once a pack has had one.
  _PackShown? _shown;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _shown?.dispose();
    super.dispose();
  }

  /// The app's providers; null outside a [ProviderScope] (a bare preview), where a pack's
  /// picture is left out rather than the page broken.
  ProviderContainer? _container() {
    try {
      return ProviderScope.containerOf(context, listen: false);
    } on StateError {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = DshSurfaces.of(context);
    final picture = widget.picture;
    var pack = _PackLook.of(context);
    // The wallpaper comes first: the pack's picture isn't even decoded under it.
    final key = picture == null ? pack?.key : null;
    if (key != null || _shown != null) {
      final shown = _shown ??= _PackShown();
      // A page under another one's route doesn't tick, and doesn't keep a decoder going either.
      shown.show(key, key == null ? null : _container(), watched: key == null || TickerMode.valuesOf(context).enabled);
      pack = pack?.showing(shown);
    }
    return _BackdropScope(
      picture: picture,
      pack: pack,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _BackdropPainter(
                    top: s.backdropTop,
                    bottom: s.backdropBottom,
                    glowPrimary: widget.glow ? s.glowPrimary : null,
                    glowSecondary: widget.glow ? s.glowSecondary : null,
                    picture: picture,
                    pack: pack,
                    pixelRatio: MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0,
                  ),
                ),
              ),
            ),
          ),
          if (picture?.video case final video?)
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: FadeTransition(
                    opacity: picture!.fade,
                    child: LayoutBuilder(
                      builder: (context, constraints) => _ClipLayer(video: video, area: constraints.biggest),
                    ),
                  ),
                ),
              ),
            ),
          Material(type: MaterialType.transparency, child: widget.child),
        ],
      ),
    );
  }
}

/// What [AppBackdrop] paints instead of its gradient: [image], baked to the screen's size (the
/// custom wallpaper), faded in at [fade] over [from] (the picture it replaces; null: the
/// gradient). [image] null fades back to the gradient. The images belong to whoever made this;
/// they must outlive it.
///
/// [live]: the picture moves. Its frames are painted in place of [image], which stays up until
/// the first one is decoded. [video]: a clip plays over [image] (its poster's bake) once its
/// first frame is on the texture.
@immutable
class BackdropPicture {
  const BackdropPicture({required this.image, this.from, this.fade = kAlwaysCompleteAnimation, this.live, this.video});

  final ui.Image? image;
  final ui.Image? from;
  final Animation<double> fade;
  final BackdropLive? live;
  final BackdropVideo? video;

  @override
  bool operator ==(Object other) =>
      other is BackdropPicture &&
      other.image == image &&
      other.from == from &&
      other.fade == fade &&
      other.live == live &&
      other.video == video;

  @override
  int get hashCode => Object.hash(image, from, fade, live, video);
}

/// A clip over the bake of its first frame: what the bake did to its still (the framing, the
/// blur, the tone), done to the playing texture as a layer of its own. [BackdropVeil] shows the
/// same clip in its band, so the bars stay one with the page.
@immutable
class BackdropVideo {
  const BackdropVideo({
    required this.clip,
    required this.size,
    required this.window,
    required this.veilTop,
    required this.veilBottom,
    this.sigma = 0,
    this.tone = 0,
  });

  final ClipTexture clip;

  /// The clip's frame as shown (rotation applied).
  final Size size;

  /// The part of a frame the screen shows, in fractions of the frame.
  final Rect window;

  /// The page's gradient: under the clip, and [tone] (0–1) of it over it.
  final Color veilTop;
  final Color veilBottom;
  final double tone;

  /// The blur's σ, in dp.
  final double sigma;

  @override
  bool operator ==(Object other) =>
      other is BackdropVideo &&
      other.clip == clip &&
      other.size == size &&
      other.window == window &&
      other.veilTop == veilTop &&
      other.veilBottom == veilBottom &&
      other.sigma == sigma &&
      other.tone == tone;

  @override
  int get hashCode => Object.hash(clip, size, window, veilTop, veilBottom, sigma, tone);
}

/// Renders a playing [BackdropVideo] filling its parent, sized to the box's layout area.
class BackdropClipView extends StatelessWidget {
  const BackdropClipView({super.key, required this.video});

  final BackdropVideo video;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _ClipLayer(video: video, area: constraints.biggest),
  );
}

