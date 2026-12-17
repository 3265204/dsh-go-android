import 'package:flutter/animation.dart';

// 默认启动画面（Material You / 极简）：系统启动图标收拢成圆角色块，色块中的鲸尾线从左到右
// 一笔绘出，随后落下「DSH Go」字标。时间线一次完成，不因动画额外久等。
//
// 舞台是一部 390 × 844 的竖屏，系统启动图标 160 × 160 在正中 (195, 422)；整个舞台按系统
// 图标大小等比缩放并以它为中心摆放。图形沿用桌面图标的 108 网格（BrandGlyph）。
//
//   0–650       系统启动图标淡出，圆角色块从 160 收拢到 112 并上移 20
//   180–1880    鲸尾线沿路径从左到右连续绘制
//   1500–1950   「DSH Go」逐字淡入并上移 6（每字错开 24ms）
//   1880–2300   绘完后的静止停留，再交给界面

abstract final class WhaleMotion {
  static const total = Duration(milliseconds: 2300);

  // The stage.
  static const cx = 195.0;
  static const cy = 422.0;

  /// The system's launch icon square on the stage.
  static const icon = 160.0;

  /// The visible part of an Android adaptive icon, in the 108 grid.
  static const iconGrid = 72.0;

  /// Resting tonal tile side and rise.
  static const restSide = 112.0;
  static const restRise = 20.0;

  /// Tile corner radius as a fraction of the side (matches the rounded-square app icon).
  static const restCorner = 56.0 / 256.0;

  /// Wordmark.
  static const wordmarkSize = 22.0;
  static const letters = 1500.0;
  static const letterGap = 24.0;
  static const letterDuration = 300.0;
  static const letterRise = 6.0;

  /// Timelines, ms.
  static const iconOut = (0.0, 180.0);
  static const morph = (0.0, 650.0);
  static const draw = (180.0, 1880.0);

  /// Material 3 easing. The line starts immediately and lands softly.
  static const settleCurve = Cubic(0.05, 0.7, 0.1, 1);
  static const drawCurve = Cubic(0.22, 0.61, 0.36, 1);
  static const enterCurve = Cubic(0.05, 0.7, 0.1, 1);

  /// Where the mark comes to rest, in stage coordinates.
  static const restCenter = Offset(cx, cy - restRise);
  static const wordmarkTop = cy - restRise + restSide / 2 + 16;
}
