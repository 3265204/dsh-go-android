import 'package:material_ui/material_ui.dart';

// SPDX-FileCopyrightText: 2026 CikeSeven
// SPDX-License-Identifier: MIT
// See THIRD_PARTY_NOTICES.md.

/// 界面使用系统字体，代码使用内置等宽字体。中文字体可能不区分 400 和 500，层级不能只靠这两档字重。
/// 应用必须声明实际支持的语言，避免统一汉字选用错误的地区字形。
abstract final class AppType {
  /// 无衬线族。`null` = 系统默认(Android:Roboto + 系统中文字体)。
  /// 将来若打包拉丁 UI 字体,只改这一处。
  static const String? sansFamily = null;

  /// 打包的等宽族名(pubspec `fonts:` 里的 family)。
  static const monoFamily = 'JetBrainsMono';

  /// Source operators remain separate glyphs (<=, !=, ->), not programming
  /// ligatures. This changes shaping only, never the text copied or selected.
  static const monoFeatures = [FontFeature.disable('calt'), FontFeature.disable('liga')];

  /// 等宽回退:系统等宽 → 中文(代码注释里的中文落到系统黑体)。
  static const monoFallback = <String>['monospace', 'Noto Sans Mono CJK SC', 'Noto Sans CJK SC'];

  /// [t] with every style's glyph locale set to [locale] (null: unchanged).
  /// The English UI passes zh_CN so Chinese content keeps Chinese shapes.
  static TextTheme withGlyphLocale(TextTheme t, Locale? locale) {
    if (locale == null) return t;
    final s = TextStyle(locale: locale);
    return t.merge(
      TextTheme(
        displayLarge: s,
        displayMedium: s,
        displaySmall: s,
        headlineLarge: s,
        headlineMedium: s,
        headlineSmall: s,
        titleLarge: s,
        titleMedium: s,
        titleSmall: s,
        bodyLarge: s,
        bodyMedium: s,
        bodySmall: s,
        labelLarge: s,
        labelMedium: s,
        labelSmall: s,
      ),
    );
  }

  /// 等宽样式统一出口 —— 业务代码禁止再写 fontFamily 字面量。
  static TextStyle mono({double size = 13, FontWeight? weight, Color? color, double height = 1.55}) {
    return TextStyle(
      fontFamily: monoFamily,
      fontFeatures: monoFeatures,
      fontFamilyFallback: monoFallback,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      leadingDistribution: TextLeadingDistribution.even,
    );
  }

  /// 工具 / 终端输出正文。
  static TextStyle monoSmall({Color? color}) => mono(size: 12, color: color, height: 1.5);

  /// 参数摘要、命令行、路径 chip、diff 统计。
  static TextStyle monoLabel({Color? color, FontWeight? weight}) =>
      mono(size: 12, color: color, weight: weight, height: 1.35);

  /// 聊天正文(用户气泡与助手正文同源,流式 → 渲染完成不跳字号)。
  ///
  /// [scale] 和 [height] 仅用于引用等不同的排版层级；文字直接沿用系统字号缩放。
  static TextStyle chatBody(BuildContext context, {double scale = 1, double? height, Color? color}) {
    final base = Theme.of(context).textTheme.bodyLarge ?? textTheme.bodyLarge!;
    return base.copyWith(fontSize: (base.fontSize ?? 16) * scale, height: height ?? base.height, color: color);
  }

  /// 欢迎语 / 空状态大字:大而轻,不靠粗。
  static TextStyle display({double size = 28, Color? color}) => TextStyle(
    fontFamily: sansFamily,
    fontSize: size,
    fontWeight: FontWeight.w300,
    height: 1.25,
    color: color,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// 字标「DSH」:无衬线粗体 + 轻微字距。
  static TextStyle wordmark({double size = 18, Color? color}) => TextStyle(
    fontFamily: sansFamily,
    fontSize: size,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.6,
    height: 1.2,
    color: color,
  );

  /// 分区小标题(「最近会话」「引擎」):小字号 + 字距,替代粗分割线。
  static TextStyle eyebrow({Color? color}) => TextStyle(
    fontFamily: sansFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.8,
    height: 1.35,
    color: color,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// 等宽数字(计时器、token 计数、百分比),防止数字跳动导致宽度抖。
  static TextStyle tabular(TextStyle style) => style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static const _even = TextLeadingDistribution.even;

  /// 界面字阶只定义排版，文字颜色由主题按配色方案应用。
  static const textTheme = TextTheme(
    displayLarge: TextStyle(fontSize: 36, fontWeight: FontWeight.w300, height: 1.2, leadingDistribution: _even),
    displayMedium: TextStyle(fontSize: 32, fontWeight: FontWeight.w300, height: 1.2, leadingDistribution: _even),
    displaySmall: TextStyle(fontSize: 28, fontWeight: FontWeight.w300, height: 1.25, leadingDistribution: _even),
    headlineLarge: TextStyle(fontSize: 26, fontWeight: FontWeight.w600, height: 1.3, leadingDistribution: _even),
    headlineMedium: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, height: 1.3, leadingDistribution: _even),
    headlineSmall: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, height: 1.35, leadingDistribution: _even),
    titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, height: 1.4, leadingDistribution: _even),
    titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.45, leadingDistribution: _even),
    titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.45, leadingDistribution: _even),
    bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w400, height: 1.65, leadingDistribution: _even),
    bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, height: 1.55, leadingDistribution: _even),
    bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, height: 1.5, leadingDistribution: _even),
    labelLarge: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      height: 1.4,
      letterSpacing: 0.1,
      leadingDistribution: _even,
    ),
    labelMedium: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      height: 1.35,
      letterSpacing: 0.2,
      leadingDistribution: _even,
    ),
    labelSmall: TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w400,
      height: 1.35,
      letterSpacing: 0.2,
      leadingDistribution: _even,
    ),
  );
}
