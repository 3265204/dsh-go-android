import 'package:flutter/animation.dart';

// 启动图标收拢，沿腹部、尾鳍和背脊画出鲸鱼。眨眼和水珠接在收笔之后，
// 与字标共用同一条时间线。舞台以系统图标为中心等比缩放。

abstract final class WhaleMotion {
  static const total = Duration(milliseconds: 2300);

  // The stage.
  static const cx = 195.0;
  static const cy = 422.0;

  /// The system's launch icon square on the stage.
  static const icon = 160.0;

  /// Resting tonal tile side and rise.
  static const restSide = 112.0;
  static const restRise = 20.0;

  /// Wordmark.
  static const wordmarkSize = 22.0;
  static const letters = 1500.0;
  static const letterGap = 24.0;
  static const letterDuration = 300.0;
  static const letterRise = 6.0;

  /// Timelines, ms.
  static const iconOut = (0.0, 180.0);
  static const morph = (0.0, 650.0);
  static const draw = (110.0, 1190.0);
  static const eye = (810.0, 1010.0);
  static const breath = (920.0, 1980.0);
  static const tail = (1190.0, 1760.0);
  static const sprout = (1060.0, 1510.0);
  static const drop = (1280.0, 1790.0);
  static const mist = (1450.0, 1990.0);
  static const blink = (1560.0, 1730.0);

  /// Material 3 easing. The line starts immediately and lands softly.
  static const settleCurve = Cubic(0.05, 0.7, 0.1, 1);
  static const drawCurve = Cubic(0.34, 0.06, 0.4, 1);
  static const enterCurve = Cubic(0.05, 0.7, 0.1, 1);

  /// Where the mark comes to rest, in stage coordinates.
  static const restCenter = Offset(cx, cy - restRise);
  static const wordmarkTop = cy - restRise + restSide / 2 + 16;
}
