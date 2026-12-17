import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import './accent.dart';
import './palette.dart';

/// Surface hierarchy for Material tonal containers.
enum SurfaceTier { chrome, sheet, card, pill }

/// Parameters for one solid Material surface role.
@immutable
class SurfaceStyle {
  const SurfaceStyle({required this.fill, required this.hairline, this.hairlineWidth = 0.5, this.shadows = const []});

  /// Solid surface fill.
  final Color fill;

  /// Hairline outline.
  final Color hairline;
  final double hairlineWidth;

  /// Material elevation shadows.
  final List<BoxShadow> shadows;

  SurfaceStyle copyWith({Color? fill, Color? hairline, double? hairlineWidth, List<BoxShadow>? shadows}) {
    return SurfaceStyle(
      fill: fill ?? this.fill,
      hairline: hairline ?? this.hairline,
      hairlineWidth: hairlineWidth ?? this.hairlineWidth,
      shadows: shadows ?? this.shadows,
    );
  }

  static SurfaceStyle lerp(SurfaceStyle a, SurfaceStyle b, double t) {
    return SurfaceStyle(
      fill: Color.lerp(a.fill, b.fill, t)!,
      hairline: Color.lerp(a.hairline, b.hairline, t)!,
      hairlineWidth: lerpDouble(a.hairlineWidth, b.hairlineWidth, t)!,
      shadows: BoxShadow.lerpList(a.shadows, b.shadows, t) ?? const [],
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SurfaceStyle &&
      other.fill == fill &&
      other.hairline == hairline &&
      other.hairlineWidth == hairlineWidth &&
      listEquals(other.shadows, shadows);

  @override
  int get hashCode => Object.hash(fill, hairline, hairlineWidth, Object.hashAll(shadows));
}

/// 页面材质扩展：背景渐变、光晕、用户气泡和四种实色表面。
///
/// 与 `DshColors` 不同，这里随 accent 变，光晕与气泡带主色调。
class DshSurfaces extends ThemeExtension<DshSurfaces> {
  const DshSurfaces({
    required this.backdropTop,
    required this.backdropBottom,
    required this.glowPrimary,
    required this.glowSecondary,
    required this.userBubble,
    required this.onUserBubble,
    required this.scrim,
    required this.chrome,
    required this.sheet,
    required this.card,
    required this.pill,
    this.accent = AppAccent.mist,
    this.hasWallpaper = false,
    this.wallpaperGuarded = false,
  });

  /// 页面竖向渐变的顶 / 底。
  final Color backdropTop;
  final Color backdropBottom;

  /// 右上角主色光晕(已含透明度)。
  final Color glowPrimary;

  /// 左下角光晕(已含透明度):配主色的邻近色,雾蓝配暮紫。
  final Color glowSecondary;

  /// 用户气泡:比页面深一档的主色调("按进去"的软气泡)。
  final Color userBubble;
  final Color onUserBubble;

  /// 抽屉 / 模态遮罩(已含透明度)。
  final Color scrim;

  final SurfaceStyle chrome;
  final SurfaceStyle sheet;
  final SurfaceStyle card;
  final SurfaceStyle pill;

  /// 这套材质出自哪套配色。主题之外另起主题的地方(分享卡、终端页)
  /// 用它照着当前配色重建,而不是退回默认。
  final AppAccent accent;

  /// 兼容字段；实色表面不再随壁纸切换成半透明材质。
  final bool hasWallpaper;

  /// 自定义壁纸且启用了自动文字保护(`guard`)。仅在受保护壁纸下将行内代码与表格表头
  /// 切换为低透明微雾底，避免未保护极端明暗壁纸上文字对比度不足。
  final bool wallpaperGuarded;

  static DshSurfaces of(BuildContext context) => Theme.of(context).extension<DshSurfaces>()!;

  static DshSurfaces? maybeOf(BuildContext context) => Theme.of(context).extension<DshSurfaces>();

  /// 壁纸背景上的柔化材质:保持前景对比度达标,同时让壁纸色温自然透出。
  /// 主题包显式覆写了 `cardFill` 时保留其卡片材质,仅置位 [hasWallpaper]。
  DshSurfaces forWallpaper(Brightness brightness, {bool preserveCardFill = false, bool guarded = true}) {
    return copyWith(hasWallpaper: false, wallpaperGuarded: guarded);
  }

  SurfaceStyle surface(SurfaceTier tier) => switch (tier) {
    SurfaceTier.chrome => chrome,
    SurfaceTier.sheet => sheet,
    SurfaceTier.card => card,
    SurfaceTier.pill => pill,
  };

  /// 浅色：跟随配色的中性色渐变与实色表面。
  factory DshSurfaces.light(AppAccent accent, {bool hasWallpaper = false}) {
    final n = NeutralTones.forAccent(accent);
    final ink = n.shadowInk;
    return DshSurfaces(
      backdropTop: n.mistTop,
      backdropBottom: n.mistBottom,
      glowPrimary: accent.glow.withValues(alpha: 0.42),
      glowSecondary: accent.haze.withValues(alpha: 0.38),
      userBubble: accent.bubble,
      onUserBubble: n.ink,
      scrim: n.scrim.withValues(alpha: 0.32),
      accent: accent,
      hasWallpaper: hasWallpaper,
      chrome: SurfaceStyle(fill: n.mistLowest, hairline: ink.withValues(alpha: 0.08)),
      sheet: SurfaceStyle(fill: n.mistLow, hairline: ink.withValues(alpha: 0.07)),
      card: SurfaceStyle(fill: n.mistLowest, hairline: ink.withValues(alpha: 0.06)),
      pill: SurfaceStyle(fill: n.mistLow, hairline: ink.withValues(alpha: 0.07)),
    );
  }

  /// 深色：跟随配色的中性色渐变与实色表面。
  factory DshSurfaces.dark(AppAccent accent, {bool hasWallpaper = false}) {
    final n = NeutralTones.forAccent(accent);
    const white = Color(0xFFFFFFFF);
    const black = Color(0xFF000000);
    return DshSurfaces(
      backdropTop: n.nightTop,
      backdropBottom: n.nightBottom,
      glowPrimary: accent.glowDark.withValues(alpha: 0.28),
      glowSecondary: accent.hazeDark.withValues(alpha: 0.24),
      userBubble: accent.bubbleDark,
      onUserBubble: n.paper,
      scrim: black.withValues(alpha: 0.48),
      accent: accent,
      hasWallpaper: hasWallpaper,
      chrome: SurfaceStyle(fill: n.nightContainer, hairline: white.withValues(alpha: 0.09)),
      sheet: SurfaceStyle(fill: n.nightLow, hairline: white.withValues(alpha: 0.08)),
      card: SurfaceStyle(fill: n.nightContainer, hairline: white.withValues(alpha: 0.07)),
      pill: SurfaceStyle(fill: n.nightHigh, hairline: white.withValues(alpha: 0.08)),
    );
  }

  @override
  DshSurfaces copyWith({
    Color? backdropTop,
    Color? backdropBottom,
    Color? glowPrimary,
    Color? glowSecondary,
    Color? userBubble,
    Color? onUserBubble,
    Color? scrim,
    SurfaceStyle? chrome,
    SurfaceStyle? sheet,
    SurfaceStyle? card,
    SurfaceStyle? pill,
    AppAccent? accent,
    bool? hasWallpaper,
    bool? wallpaperGuarded,
  }) {
    return DshSurfaces(
      backdropTop: backdropTop ?? this.backdropTop,
      backdropBottom: backdropBottom ?? this.backdropBottom,
      glowPrimary: glowPrimary ?? this.glowPrimary,
      glowSecondary: glowSecondary ?? this.glowSecondary,
      userBubble: userBubble ?? this.userBubble,
      onUserBubble: onUserBubble ?? this.onUserBubble,
      scrim: scrim ?? this.scrim,
      chrome: chrome ?? this.chrome,
      sheet: sheet ?? this.sheet,
      card: card ?? this.card,
      pill: pill ?? this.pill,
      accent: accent ?? this.accent,
      hasWallpaper: hasWallpaper ?? this.hasWallpaper,
      wallpaperGuarded: wallpaperGuarded ?? this.wallpaperGuarded,
    );
  }

  @override
  DshSurfaces lerp(DshSurfaces? other, double t) {
    if (other is! DshSurfaces) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return DshSurfaces(
      backdropTop: mix(backdropTop, other.backdropTop),
      backdropBottom: mix(backdropBottom, other.backdropBottom),
      glowPrimary: mix(glowPrimary, other.glowPrimary),
      glowSecondary: mix(glowSecondary, other.glowSecondary),
      userBubble: mix(userBubble, other.userBubble),
      onUserBubble: mix(onUserBubble, other.onUserBubble),
      scrim: mix(scrim, other.scrim),
      chrome: SurfaceStyle.lerp(chrome, other.chrome, t),
      sheet: SurfaceStyle.lerp(sheet, other.sheet, t),
      card: SurfaceStyle.lerp(card, other.card, t),
      pill: SurfaceStyle.lerp(pill, other.pill, t),
      accent: t < 0.5 ? accent : other.accent,
      hasWallpaper: t < 0.5 ? hasWallpaper : other.hasWallpaper,
      wallpaperGuarded: t < 0.5 ? wallpaperGuarded : other.wallpaperGuarded,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DshSurfaces &&
      other.backdropTop == backdropTop &&
      other.backdropBottom == backdropBottom &&
      other.glowPrimary == glowPrimary &&
      other.glowSecondary == glowSecondary &&
      other.userBubble == userBubble &&
      other.onUserBubble == onUserBubble &&
      other.scrim == scrim &&
      other.chrome == chrome &&
      other.sheet == sheet &&
      other.card == card &&
      other.pill == pill &&
      other.accent == accent &&
      other.hasWallpaper == hasWallpaper &&
      other.wallpaperGuarded == wallpaperGuarded;

  @override
  int get hashCode => Object.hash(
    backdropTop,
    backdropBottom,
    glowPrimary,
    glowSecondary,
    userBubble,
    onUserBubble,
    scrim,
    chrome,
    sheet,
    card,
    pill,
    accent,
    hasWallpaper,
    wallpaperGuarded,
  );
}
