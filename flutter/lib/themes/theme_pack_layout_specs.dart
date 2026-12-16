part of './theme_pack.dart';

@immutable
class ThemeSurfaceSpec {
  const ThemeSurfaceSpec({
    this.preset = ThemeSurfacePreset.paper,
    this.cardOpacity,
    this.pillOpacity,
    this.hairlineWidth,
    this.shadowOpacity,
    this.backdropImage,
    this.backdropOpacity = 0.18,
    this.backdropRepeat = false,
    this.backdropAnimate = true,
    this.backdropBlur = 0.0,
    this.backdropAlign = ThemeBackdropAlign.center,
    this.pattern = ThemeBackdropPattern.none,
    this.patternOpacity = 0.06,
    this.patternScale = 1.0,
    this.glowLayout = ThemeGlowLayout.corners,
    this.backdropGradient = ThemeBackdropGradient.vertical,
  });

  final ThemeSurfacePreset preset;
  final double? cardOpacity;
  final double? pillOpacity;
  final double? hairlineWidth;
  final double? shadowOpacity;
  final String? backdropImage;
  final double backdropOpacity;
  final bool backdropRepeat;
  final bool backdropAnimate;
  final double backdropBlur;
  final ThemeBackdropAlign backdropAlign;
  final ThemeBackdropPattern pattern;
  final double patternOpacity;
  final double patternScale;
  final ThemeGlowLayout glowLayout;
  final ThemeBackdropGradient backdropGradient;

  static const _keys = {
    'preset',
    'cardOpacity',
    'pillOpacity',
    'hairlineWidth',
    'shadowOpacity',
    'backdropImage',
    'backdropOpacity',
    'backdropRepeat',
    'backdropAnimate',
    'backdropBlur',
    'backdropAlign',
    'pattern',
    'patternOpacity',
    'patternScale',
    'glowLayout',
    'backdropGradient',
  };

  factory ThemeSurfaceSpec.parse(Object? raw) {
    if (raw == null) return const ThemeSurfaceSpec();
    if (raw is! Map) throw const FormatException('surfaces must be an object');
    for (final key in raw.keys) {
      if (key is! String || !_keys.contains(key)) {
        throw FormatException('surfaces.$key is not supported');
      }
    }
    T pick<T extends Enum>(String key, List<T> values, T fallback) {
      final v = raw[key];
      if (v == null) return fallback;
      final hit = values.asNameMap()[v];
      if (hit == null) throw FormatException('surfaces.$key is invalid');
      return hit;
    }

    double? bounded(String key, double min, double max) {
      final v = raw[key];
      if (v == null) return null;
      if (v is! num || !v.isFinite || v < min || v > max) {
        throw FormatException('surfaces.$key must be between $min and $max');
      }
      return v.toDouble();
    }

    bool flag(String key, bool fallback) {
      final v = raw[key];
      if (v == null) return fallback;
      if (v is! bool) throw FormatException('surfaces.$key must be a boolean');
      return v;
    }

    return ThemeSurfaceSpec(
      preset: pick('preset', ThemeSurfacePreset.values, ThemeSurfacePreset.paper),
      cardOpacity: bounded('cardOpacity', 0, 1),
      pillOpacity: bounded('pillOpacity', 0, 1),
      hairlineWidth: bounded('hairlineWidth', 0, 3),
      shadowOpacity: bounded('shadowOpacity', 0, 1),
      backdropImage: _imageAsset(raw['backdropImage'], 'surfaces.backdropImage'),
      backdropOpacity: bounded('backdropOpacity', 0, 1) ?? 0.18,
      backdropRepeat: flag('backdropRepeat', false),
      backdropAnimate: flag('backdropAnimate', true),
      backdropBlur: bounded('backdropBlur', 0, 40) ?? 0.0,
      backdropAlign: pick('backdropAlign', ThemeBackdropAlign.values, ThemeBackdropAlign.center),
      pattern: pick('pattern', ThemeBackdropPattern.values, ThemeBackdropPattern.none),
      patternOpacity: bounded('patternOpacity', 0, 1) ?? 0.06,
      patternScale: bounded('patternScale', 0.5, 3) ?? 1.0,
      glowLayout: pick('glowLayout', ThemeGlowLayout.values, ThemeGlowLayout.corners),
      backdropGradient: pick('backdropGradient', ThemeBackdropGradient.values, ThemeBackdropGradient.vertical),
    );
  }

  /// Nullable fields take a getter so they can be set back to null.
  ThemeSurfaceSpec copyWith({
    ThemeSurfacePreset? preset,
    ValueGetter<double?>? cardOpacity,
    ValueGetter<double?>? pillOpacity,
    ValueGetter<double?>? hairlineWidth,
    ValueGetter<double?>? shadowOpacity,
    ValueGetter<String?>? backdropImage,
    double? backdropOpacity,
    bool? backdropRepeat,
    bool? backdropAnimate,
    double? backdropBlur,
    ThemeBackdropAlign? backdropAlign,
    ThemeBackdropPattern? pattern,
    double? patternOpacity,
    double? patternScale,
    ThemeGlowLayout? glowLayout,
    ThemeBackdropGradient? backdropGradient,
  }) => ThemeSurfaceSpec(
    preset: preset ?? this.preset,
    cardOpacity: cardOpacity != null ? cardOpacity() : this.cardOpacity,
    pillOpacity: pillOpacity != null ? pillOpacity() : this.pillOpacity,
    hairlineWidth: hairlineWidth != null ? hairlineWidth() : this.hairlineWidth,
    shadowOpacity: shadowOpacity != null ? shadowOpacity() : this.shadowOpacity,
    backdropImage: backdropImage != null ? backdropImage() : this.backdropImage,
    backdropOpacity: backdropOpacity ?? this.backdropOpacity,
    backdropRepeat: backdropRepeat ?? this.backdropRepeat,
    backdropAnimate: backdropAnimate ?? this.backdropAnimate,
    backdropBlur: backdropBlur ?? this.backdropBlur,
    backdropAlign: backdropAlign ?? this.backdropAlign,
    pattern: pattern ?? this.pattern,
    patternOpacity: patternOpacity ?? this.patternOpacity,
    patternScale: patternScale ?? this.patternScale,
    glowLayout: glowLayout ?? this.glowLayout,
    backdropGradient: backdropGradient ?? this.backdropGradient,
  );

  Map<String, Object?> toJson() => {
    'preset': preset.name,
    if (cardOpacity != null) 'cardOpacity': cardOpacity,
    if (pillOpacity != null) 'pillOpacity': pillOpacity,
    if (hairlineWidth != null) 'hairlineWidth': hairlineWidth,
    if (shadowOpacity != null) 'shadowOpacity': shadowOpacity,
    if (backdropImage != null) 'backdropImage': backdropImage,
    if (backdropOpacity != 0.18) 'backdropOpacity': backdropOpacity,
    if (backdropRepeat) 'backdropRepeat': true,
    if (!backdropAnimate) 'backdropAnimate': false,
    if (backdropBlur != 0.0) 'backdropBlur': backdropBlur,
    if (backdropAlign != ThemeBackdropAlign.center) 'backdropAlign': backdropAlign.name,
    if (pattern != ThemeBackdropPattern.none) 'pattern': pattern.name,
    if (patternOpacity != 0.06) 'patternOpacity': patternOpacity,
    if (patternScale != 1.0) 'patternScale': patternScale,
    if (glowLayout != ThemeGlowLayout.corners) 'glowLayout': glowLayout.name,
    if (backdropGradient != ThemeBackdropGradient.vertical) 'backdropGradient': backdropGradient.name,
  };

  @override
  bool operator ==(Object other) =>
      other is ThemeSurfaceSpec &&
      other.preset == preset &&
      other.cardOpacity == cardOpacity &&
      other.pillOpacity == pillOpacity &&
      other.hairlineWidth == hairlineWidth &&
      other.shadowOpacity == shadowOpacity &&
      other.backdropImage == backdropImage &&
      other.backdropOpacity == backdropOpacity &&
      other.backdropRepeat == backdropRepeat &&
      other.backdropAnimate == backdropAnimate &&
      other.backdropBlur == backdropBlur &&
      other.backdropAlign == backdropAlign &&
      other.pattern == pattern &&
      other.patternOpacity == patternOpacity &&
      other.patternScale == patternScale &&
      other.glowLayout == glowLayout &&
      other.backdropGradient == backdropGradient;

  @override
  int get hashCode => Object.hash(
    preset,
    cardOpacity,
    pillOpacity,
    hairlineWidth,
    shadowOpacity,
    backdropImage,
    backdropOpacity,
    backdropRepeat,
    backdropAnimate,
    backdropBlur,
    backdropAlign,
    pattern,
    patternOpacity,
    patternScale,
    glowLayout,
    backdropGradient,
  );
}

@immutable
class ThemeTypographySpec {
  const ThemeTypographySpec({
    this.uiFont = 'system',
    this.readingFont = 'system',
    this.headingFont = 'system',
    this.codeFont = 'JetBrainsMono',
    this.readingScale = 1.0,
    this.readingLineHeight = 1.55,
    this.headingScale = 1.0,
    this.readingLetterSpacing = 0.0,
    this.headingLetterSpacing = 0.0,
    this.headingWeight,
    this.codeScale = 1.0,
  });

  final String uiFont;
  final String readingFont;
  final String headingFont;
  final String codeFont;
  final double readingScale;
  final double readingLineHeight;
  final double headingScale;
  final double readingLetterSpacing;
  final double headingLetterSpacing;

  /// A FontWeight value (300..900); null keeps each heading's own weight.
  final int? headingWeight;
  final double codeScale;

  static const _keys = {
    'uiFont',
    'readingFont',
    'headingFont',
    'codeFont',
    'readingScale',
    'readingLineHeight',
    'headingScale',
    'readingLetterSpacing',
    'headingLetterSpacing',
    'headingWeight',
    'codeScale',
  };

  static const _builtInRoles = {'system', 'serif', 'mono', 'JetBrainsMono', 'monospace'};

  static bool isCustomFontAsset(String value) => !_builtInRoles.contains(value);

  Set<String> get referencedFontFiles => {
    if (isCustomFontAsset(uiFont)) uiFont,
    if (isCustomFontAsset(readingFont)) readingFont,
    if (isCustomFontAsset(headingFont)) headingFont,
    if (isCustomFontAsset(codeFont)) codeFont,
  };

  factory ThemeTypographySpec.parse(Object? raw) {
    if (raw == null) return const ThemeTypographySpec();
    if (raw is! Map) throw const FormatException('typography must be an object');
    for (final key in raw.keys) {
      if (key is! String || !_keys.contains(key)) {
        throw FormatException('typography.$key is not supported');
      }
    }
    String fontRole(String key, String fallback) {
      final v = raw[key];
      if (v == null) return fallback;
      if (v is! String) throw FormatException('typography.$key must be a string');
      if (_builtInRoles.contains(v)) return v;
      if (isSafeThemeAssetName(v, const ['.ttf', '.otf'])) return v;
      throw FormatException('typography.$key must be system, serif, mono, or a local .ttf/.otf filename');
    }

    double bounded(String key, double min, double max, double fallback) {
      final v = raw[key];
      if (v == null) return fallback;
      if (v is! num || !v.isFinite || v < min || v > max) {
        throw FormatException('typography.$key must be between $min and $max');
      }
      return v.toDouble();
    }

    int? headingWeight;
    final weight = raw['headingWeight'];
    if (weight != null) {
      if (weight is! num || !weight.isFinite || weight < 300 || weight > 900 || weight % 100 != 0) {
        throw const FormatException('typography.headingWeight must be a multiple of 100 between 300 and 900');
      }
      headingWeight = weight.toInt();
    }

    return ThemeTypographySpec(
      uiFont: fontRole('uiFont', 'system'),
      readingFont: fontRole('readingFont', 'system'),
      headingFont: fontRole('headingFont', 'system'),
      codeFont: fontRole('codeFont', 'JetBrainsMono'),
      readingScale: bounded('readingScale', 0.85, 1.25, 1.0),
      readingLineHeight: bounded('readingLineHeight', 1.2, 2.0, 1.55),
      headingScale: bounded('headingScale', 0.85, 1.35, 1.0),
      readingLetterSpacing: bounded('readingLetterSpacing', -0.5, 2.0, 0.0),
      headingLetterSpacing: bounded('headingLetterSpacing', -1.0, 4.0, 0.0),
      headingWeight: headingWeight,
      codeScale: bounded('codeScale', 0.85, 1.2, 1.0),
    );
  }

  /// Nullable fields take a getter so they can be set back to null.
  ThemeTypographySpec copyWith({
    String? uiFont,
    String? readingFont,
    String? headingFont,
    String? codeFont,
    double? readingScale,
    double? readingLineHeight,
    double? headingScale,
    double? readingLetterSpacing,
    double? headingLetterSpacing,
    ValueGetter<int?>? headingWeight,
    double? codeScale,
  }) => ThemeTypographySpec(
    uiFont: uiFont ?? this.uiFont,
    readingFont: readingFont ?? this.readingFont,
    headingFont: headingFont ?? this.headingFont,
    codeFont: codeFont ?? this.codeFont,
    readingScale: readingScale ?? this.readingScale,
    readingLineHeight: readingLineHeight ?? this.readingLineHeight,
    headingScale: headingScale ?? this.headingScale,
    readingLetterSpacing: readingLetterSpacing ?? this.readingLetterSpacing,
    headingLetterSpacing: headingLetterSpacing ?? this.headingLetterSpacing,
    headingWeight: headingWeight != null ? headingWeight() : this.headingWeight,
    codeScale: codeScale ?? this.codeScale,
  );

  Map<String, Object?> toJson() => {
    if (uiFont != 'system') 'uiFont': uiFont,
    if (readingFont != 'system') 'readingFont': readingFont,
    if (headingFont != 'system') 'headingFont': headingFont,
    if (codeFont != 'JetBrainsMono') 'codeFont': codeFont,
    if (readingScale != 1.0) 'readingScale': readingScale,
    if (readingLineHeight != 1.55) 'readingLineHeight': readingLineHeight,
    if (headingScale != 1.0) 'headingScale': headingScale,
    if (readingLetterSpacing != 0.0) 'readingLetterSpacing': readingLetterSpacing,
    if (headingLetterSpacing != 0.0) 'headingLetterSpacing': headingLetterSpacing,
    if (headingWeight != null) 'headingWeight': headingWeight,
    if (codeScale != 1.0) 'codeScale': codeScale,
  };

  @override
  bool operator ==(Object other) =>
      other is ThemeTypographySpec &&
      other.uiFont == uiFont &&
      other.readingFont == readingFont &&
      other.headingFont == headingFont &&
      other.codeFont == codeFont &&
      other.readingScale == readingScale &&
      other.readingLineHeight == readingLineHeight &&
      other.headingScale == headingScale &&
      other.readingLetterSpacing == readingLetterSpacing &&
      other.headingLetterSpacing == headingLetterSpacing &&
      other.headingWeight == headingWeight &&
      other.codeScale == codeScale;

  @override
  int get hashCode => Object.hash(
    uiFont,
    readingFont,
    headingFont,
    codeFont,
    readingScale,
    readingLineHeight,
    headingScale,
    readingLetterSpacing,
    headingLetterSpacing,
    headingWeight,
    codeScale,
  );
}

@immutable
class ThemeShapeSpec {
  const ThemeShapeSpec({
    this.cornerScale = 1.0,
    this.borderWidth = 0.5,
    this.turnGap = 24.0,
    this.inTurnGap = 8.0,
    this.gutter = 16.0,
    this.cornerStyle = ThemeCornerStyle.round,
    this.bubbleCorners = ThemeBubbleCorners.uniform,
    this.bubbleRadius,
    this.cardRadius,
    this.codeRadius,
    this.composerRadius,
    this.bubblePadH = 16.0,
    this.bubblePadV = 8.0,
    this.bubbleMaxWidth = 0.82,
  });

  final double cornerScale;
  final double borderWidth;
  final double turnGap;
  final double inTurnGap;
  final double gutter;
  final ThemeCornerStyle cornerStyle;
  final ThemeBubbleCorners bubbleCorners;

  /// Absolute radii in dp; null derives the radius from [cornerScale].
  final double? bubbleRadius;
  final double? cardRadius;
  final double? codeRadius;
  final double? composerRadius;
  final double bubblePadH;
  final double bubblePadV;

  /// Max user bubble width as a fraction of the chat column (0.65–0.92).
  final double bubbleMaxWidth;

  static const _keys = {
    'cornerScale',
    'borderWidth',
    'turnGap',
    'inTurnGap',
    'gutter',
    'cornerStyle',
    'bubbleCorners',
    'bubbleRadius',
    'cardRadius',
    'codeRadius',
    'composerRadius',
    'bubblePadH',
    'bubblePadV',
    'bubbleMaxWidth',
  };

  factory ThemeShapeSpec.parse(Object? raw) {
    if (raw == null) return const ThemeShapeSpec();
    if (raw is! Map) throw const FormatException('shapes must be an object');
    for (final key in raw.keys) {
      if (key is! String || !_keys.contains(key)) {
        throw FormatException('shapes.$key is not supported');
      }
    }
    T pick<T extends Enum>(String key, List<T> values, T fallback) {
      final v = raw[key];
      if (v == null) return fallback;
      final hit = values.asNameMap()[v];
      if (hit == null) throw FormatException('shapes.$key is invalid');
      return hit;
    }

    double? bounded(String key, double min, double max) {
      final v = raw[key];
      if (v == null) return null;
      if (v is! num || !v.isFinite || v < min || v > max) {
        throw FormatException('shapes.$key must be between $min and $max');
      }
      return v.toDouble();
    }

    return ThemeShapeSpec(
      cornerScale: bounded('cornerScale', 0.0, 1.6) ?? 1.0,
      borderWidth: bounded('borderWidth', 0.0, 2.5) ?? 0.5,
      turnGap: bounded('turnGap', 12.0, 40.0) ?? 24.0,
      inTurnGap: bounded('inTurnGap', 4.0, 20.0) ?? 8.0,
      gutter: bounded('gutter', 10.0, 28.0) ?? 16.0,
      cornerStyle: pick('cornerStyle', ThemeCornerStyle.values, ThemeCornerStyle.round),
      bubbleCorners: pick('bubbleCorners', ThemeBubbleCorners.values, ThemeBubbleCorners.uniform),
      bubbleRadius: bounded('bubbleRadius', 0.0, 36.0),
      cardRadius: bounded('cardRadius', 0.0, 36.0),
      codeRadius: bounded('codeRadius', 0.0, 36.0),
      composerRadius: bounded('composerRadius', 0.0, 36.0),
      bubblePadH: bounded('bubblePadH', 10.0, 24.0) ?? 16.0,
      bubblePadV: bounded('bubblePadV', 6.0, 16.0) ?? 8.0,
      bubbleMaxWidth: bounded('bubbleMaxWidth', 0.65, 0.92) ?? 0.82,
    );
  }

  /// Nullable fields take a getter so they can be set back to null.
  ThemeShapeSpec copyWith({
    double? cornerScale,
    double? borderWidth,
    double? turnGap,
    double? inTurnGap,
    double? gutter,
    ThemeCornerStyle? cornerStyle,
    ThemeBubbleCorners? bubbleCorners,
    ValueGetter<double?>? bubbleRadius,
    ValueGetter<double?>? cardRadius,
    ValueGetter<double?>? codeRadius,
    ValueGetter<double?>? composerRadius,
    double? bubblePadH,
    double? bubblePadV,
    double? bubbleMaxWidth,
  }) => ThemeShapeSpec(
    cornerScale: cornerScale ?? this.cornerScale,
    borderWidth: borderWidth ?? this.borderWidth,
    turnGap: turnGap ?? this.turnGap,
    inTurnGap: inTurnGap ?? this.inTurnGap,
    gutter: gutter ?? this.gutter,
    cornerStyle: cornerStyle ?? this.cornerStyle,
    bubbleCorners: bubbleCorners ?? this.bubbleCorners,
    bubbleRadius: bubbleRadius != null ? bubbleRadius() : this.bubbleRadius,
    cardRadius: cardRadius != null ? cardRadius() : this.cardRadius,
    codeRadius: codeRadius != null ? codeRadius() : this.codeRadius,
    composerRadius: composerRadius != null ? composerRadius() : this.composerRadius,
    bubblePadH: bubblePadH ?? this.bubblePadH,
    bubblePadV: bubblePadV ?? this.bubblePadV,
    bubbleMaxWidth: bubbleMaxWidth ?? this.bubbleMaxWidth,
  );

  Map<String, Object?> toJson() => {
    if (cornerScale != 1.0) 'cornerScale': cornerScale,
    if (borderWidth != 0.5) 'borderWidth': borderWidth,
    if (turnGap != 24.0) 'turnGap': turnGap,
    if (inTurnGap != 8.0) 'inTurnGap': inTurnGap,
    if (gutter != 16.0) 'gutter': gutter,
    if (cornerStyle != ThemeCornerStyle.round) 'cornerStyle': cornerStyle.name,
    if (bubbleCorners != ThemeBubbleCorners.uniform) 'bubbleCorners': bubbleCorners.name,
    if (bubbleRadius != null) 'bubbleRadius': bubbleRadius,
    if (cardRadius != null) 'cardRadius': cardRadius,
    if (codeRadius != null) 'codeRadius': codeRadius,
    if (composerRadius != null) 'composerRadius': composerRadius,
    if (bubblePadH != 16.0) 'bubblePadH': bubblePadH,
    if (bubblePadV != 8.0) 'bubblePadV': bubblePadV,
    if (bubbleMaxWidth != 0.82) 'bubbleMaxWidth': bubbleMaxWidth,
  };

  @override
  bool operator ==(Object other) =>
      other is ThemeShapeSpec &&
      other.cornerScale == cornerScale &&
      other.borderWidth == borderWidth &&
      other.turnGap == turnGap &&
      other.inTurnGap == inTurnGap &&
      other.gutter == gutter &&
      other.cornerStyle == cornerStyle &&
      other.bubbleCorners == bubbleCorners &&
      other.bubbleRadius == bubbleRadius &&
      other.cardRadius == cardRadius &&
      other.codeRadius == codeRadius &&
      other.composerRadius == composerRadius &&
      other.bubblePadH == bubblePadH &&
      other.bubblePadV == bubblePadV &&
      other.bubbleMaxWidth == bubbleMaxWidth;

  @override
  int get hashCode => Object.hash(
    cornerScale,
    borderWidth,
    turnGap,
    inTurnGap,
    gutter,
    cornerStyle,
    bubbleCorners,
    bubbleRadius,
    cardRadius,
    codeRadius,
    composerRadius,
    bubblePadH,
    bubblePadV,
    bubbleMaxWidth,
  );
}

@immutable
class ThemeComponentSpec {
  const ThemeComponentSpec({
    this.headerStyle = ThemeHeaderStyle.surface,
    this.composerStyle = ThemeComposerStyle.surface,
    this.sendButtonStyle = ThemeSendButtonStyle.primary,
    this.userBubbleStyle = ThemeUserBubbleStyle.soft,
    this.assistantStyle = ThemeAssistantStyle.plain,
    this.useReadingFontForReply = false,
    this.suggestionCardStyle = ThemeSuggestionCardStyle.soft,
    this.codeBlockStyle = ThemeCodeBlockStyle.well,
    this.sendButtonShape = ThemeSendButtonShape.circle,
    this.codeHeaderStyle = ThemeCodeHeaderStyle.bar,
    this.turnDivider = ThemeTurnDivider.none,
    this.headingStyle = ThemeHeadingStyle.plain,
    this.bulletStyle = ThemeBulletStyle.dot,
    this.headerTitleFont = ThemeHeaderTitleFont.ui,
    this.userLabel,
    this.assistantLabel,
    this.assistantAvatar,
    this.userAvatar,
    this.composerHint,
  });

  final ThemeHeaderStyle headerStyle;
  final ThemeComposerStyle composerStyle;
  final ThemeSendButtonStyle sendButtonStyle;
  final ThemeUserBubbleStyle userBubbleStyle;
  final ThemeAssistantStyle assistantStyle;
  final bool useReadingFontForReply;
  final ThemeSuggestionCardStyle suggestionCardStyle;
  final ThemeCodeBlockStyle codeBlockStyle;
  final ThemeSendButtonShape sendButtonShape;
  final ThemeCodeHeaderStyle codeHeaderStyle;
  final ThemeTurnDivider turnDivider;
  final ThemeHeadingStyle headingStyle;
  final ThemeBulletStyle bulletStyle;
  final ThemeHeaderTitleFont headerTitleFont;
  final ThemeLocalizedText? userLabel;
  final ThemeLocalizedText? assistantLabel;
  final String? assistantAvatar;
  final String? userAvatar;
  final ThemeLocalizedText? composerHint;

  static const _keys = {
    'headerStyle',
    'composerStyle',
    'sendButtonStyle',
    'userBubbleStyle',
    'assistantStyle',
    'useReadingFontForReply',
    'suggestionCardStyle',
    'codeBlockStyle',
    'sendButtonShape',
    'codeHeaderStyle',
    'turnDivider',
    'headingStyle',
    'bulletStyle',
    'headerTitleFont',
    'userLabel',
    'assistantLabel',
    'assistantAvatar',
    'userAvatar',
    'composerHint',
  };

  factory ThemeComponentSpec.parse(Object? raw) {
    if (raw == null) return const ThemeComponentSpec();
    if (raw is! Map) throw const FormatException('components must be an object');
    for (final key in raw.keys) {
      if (key is! String || !_keys.contains(key)) {
        throw FormatException('components.$key is not supported');
      }
    }
    T pick<T extends Enum>(String key, List<T> values, T fallback) {
      final v = raw[key];
      if (v == null) return fallback;
      final hit = values.asNameMap()[v];
      if (hit == null) throw FormatException('components.$key is invalid');
      return hit;
    }

    final useReading = raw['useReadingFontForReply'];
    if (useReading != null && useReading is! bool) {
      throw const FormatException('components.useReadingFontForReply must be a boolean');
    }

    return ThemeComponentSpec(
      headerStyle: pick('headerStyle', ThemeHeaderStyle.values, ThemeHeaderStyle.surface),
      composerStyle: pick('composerStyle', ThemeComposerStyle.values, ThemeComposerStyle.surface),
      sendButtonStyle: pick('sendButtonStyle', ThemeSendButtonStyle.values, ThemeSendButtonStyle.primary),
      userBubbleStyle: pick('userBubbleStyle', ThemeUserBubbleStyle.values, ThemeUserBubbleStyle.soft),
      assistantStyle: pick('assistantStyle', ThemeAssistantStyle.values, ThemeAssistantStyle.plain),
      useReadingFontForReply: (useReading as bool?) ?? false,
      suggestionCardStyle: pick('suggestionCardStyle', ThemeSuggestionCardStyle.values, ThemeSuggestionCardStyle.soft),
      codeBlockStyle: pick('codeBlockStyle', ThemeCodeBlockStyle.values, ThemeCodeBlockStyle.well),
      sendButtonShape: pick('sendButtonShape', ThemeSendButtonShape.values, ThemeSendButtonShape.circle),
      codeHeaderStyle: pick('codeHeaderStyle', ThemeCodeHeaderStyle.values, ThemeCodeHeaderStyle.bar),
      turnDivider: pick('turnDivider', ThemeTurnDivider.values, ThemeTurnDivider.none),
      headingStyle: pick('headingStyle', ThemeHeadingStyle.values, ThemeHeadingStyle.plain),
      bulletStyle: pick('bulletStyle', ThemeBulletStyle.values, ThemeBulletStyle.dot),
      headerTitleFont: pick('headerTitleFont', ThemeHeaderTitleFont.values, ThemeHeaderTitleFont.ui),
      userLabel: ThemeLocalizedText.parse(raw['userLabel'], 'components.userLabel', 16),
      assistantLabel: ThemeLocalizedText.parse(raw['assistantLabel'], 'components.assistantLabel', 16),
      assistantAvatar: _imageAsset(raw['assistantAvatar'], 'components.assistantAvatar'),
      userAvatar: _imageAsset(raw['userAvatar'], 'components.userAvatar'),
      composerHint: ThemeLocalizedText.parse(raw['composerHint'], 'components.composerHint', 30),
    );
  }

  /// Nullable fields take a getter so they can be set back to null.
  ThemeComponentSpec copyWith({
    ThemeHeaderStyle? headerStyle,
    ThemeComposerStyle? composerStyle,
    ThemeSendButtonStyle? sendButtonStyle,
    ThemeUserBubbleStyle? userBubbleStyle,
    ThemeAssistantStyle? assistantStyle,
    bool? useReadingFontForReply,
    ThemeSuggestionCardStyle? suggestionCardStyle,
    ThemeCodeBlockStyle? codeBlockStyle,
    ThemeSendButtonShape? sendButtonShape,
    ThemeCodeHeaderStyle? codeHeaderStyle,
    ThemeTurnDivider? turnDivider,
    ThemeHeadingStyle? headingStyle,
    ThemeBulletStyle? bulletStyle,
    ThemeHeaderTitleFont? headerTitleFont,
    ValueGetter<ThemeLocalizedText?>? userLabel,
    ValueGetter<ThemeLocalizedText?>? assistantLabel,
    ValueGetter<String?>? assistantAvatar,
    ValueGetter<String?>? userAvatar,
    ValueGetter<ThemeLocalizedText?>? composerHint,
  }) => ThemeComponentSpec(
    headerStyle: headerStyle ?? this.headerStyle,
    composerStyle: composerStyle ?? this.composerStyle,
    sendButtonStyle: sendButtonStyle ?? this.sendButtonStyle,
    userBubbleStyle: userBubbleStyle ?? this.userBubbleStyle,
    assistantStyle: assistantStyle ?? this.assistantStyle,
    useReadingFontForReply: useReadingFontForReply ?? this.useReadingFontForReply,
    suggestionCardStyle: suggestionCardStyle ?? this.suggestionCardStyle,
    codeBlockStyle: codeBlockStyle ?? this.codeBlockStyle,
    sendButtonShape: sendButtonShape ?? this.sendButtonShape,
    codeHeaderStyle: codeHeaderStyle ?? this.codeHeaderStyle,
    turnDivider: turnDivider ?? this.turnDivider,
    headingStyle: headingStyle ?? this.headingStyle,
    bulletStyle: bulletStyle ?? this.bulletStyle,
    headerTitleFont: headerTitleFont ?? this.headerTitleFont,
    userLabel: userLabel != null ? userLabel() : this.userLabel,
    assistantLabel: assistantLabel != null ? assistantLabel() : this.assistantLabel,
    assistantAvatar: assistantAvatar != null ? assistantAvatar() : this.assistantAvatar,
    userAvatar: userAvatar != null ? userAvatar() : this.userAvatar,
    composerHint: composerHint != null ? composerHint() : this.composerHint,
  );

  Map<String, Object?> toJson() => {
    if (headerStyle != ThemeHeaderStyle.surface) 'headerStyle': headerStyle.name,
    if (composerStyle != ThemeComposerStyle.surface) 'composerStyle': composerStyle.name,
    if (sendButtonStyle != ThemeSendButtonStyle.primary) 'sendButtonStyle': sendButtonStyle.name,
    if (userBubbleStyle != ThemeUserBubbleStyle.soft) 'userBubbleStyle': userBubbleStyle.name,
    if (assistantStyle != ThemeAssistantStyle.plain) 'assistantStyle': assistantStyle.name,
    if (useReadingFontForReply) 'useReadingFontForReply': true,
    if (suggestionCardStyle != ThemeSuggestionCardStyle.soft) 'suggestionCardStyle': suggestionCardStyle.name,
    if (codeBlockStyle != ThemeCodeBlockStyle.well) 'codeBlockStyle': codeBlockStyle.name,
    if (sendButtonShape != ThemeSendButtonShape.circle) 'sendButtonShape': sendButtonShape.name,
    if (codeHeaderStyle != ThemeCodeHeaderStyle.bar) 'codeHeaderStyle': codeHeaderStyle.name,
    if (turnDivider != ThemeTurnDivider.none) 'turnDivider': turnDivider.name,
    if (headingStyle != ThemeHeadingStyle.plain) 'headingStyle': headingStyle.name,
    if (bulletStyle != ThemeBulletStyle.dot) 'bulletStyle': bulletStyle.name,
    if (headerTitleFont != ThemeHeaderTitleFont.ui) 'headerTitleFont': headerTitleFont.name,
    if (userLabel != null) 'userLabel': userLabel!.toJson(),
    if (assistantLabel != null) 'assistantLabel': assistantLabel!.toJson(),
    if (assistantAvatar != null) 'assistantAvatar': assistantAvatar,
    if (userAvatar != null) 'userAvatar': userAvatar,
    if (composerHint != null) 'composerHint': composerHint!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is ThemeComponentSpec &&
      other.headerStyle == headerStyle &&
      other.composerStyle == composerStyle &&
      other.sendButtonStyle == sendButtonStyle &&
      other.userBubbleStyle == userBubbleStyle &&
      other.assistantStyle == assistantStyle &&
      other.useReadingFontForReply == useReadingFontForReply &&
      other.suggestionCardStyle == suggestionCardStyle &&
      other.codeBlockStyle == codeBlockStyle &&
      other.sendButtonShape == sendButtonShape &&
      other.codeHeaderStyle == codeHeaderStyle &&
      other.turnDivider == turnDivider &&
      other.headingStyle == headingStyle &&
      other.bulletStyle == bulletStyle &&
      other.headerTitleFont == headerTitleFont &&
      other.userLabel == userLabel &&
      other.assistantLabel == assistantLabel &&
      other.assistantAvatar == assistantAvatar &&
      other.userAvatar == userAvatar &&
      other.composerHint == composerHint;

  @override
  int get hashCode => Object.hash(
    headerStyle,
    composerStyle,
    sendButtonStyle,
    userBubbleStyle,
    assistantStyle,
    useReadingFontForReply,
    suggestionCardStyle,
    codeBlockStyle,
    sendButtonShape,
    codeHeaderStyle,
    turnDivider,
    headingStyle,
    bulletStyle,
    headerTitleFont,
    userLabel,
    assistantLabel,
    assistantAvatar,
    userAvatar,
    composerHint,
  );
}

@immutable
class ThemeEmptyStateSpec {
  const ThemeEmptyStateSpec({
    this.layout = ThemeEmptyLayout.centered,
    this.heroStyle = ThemeHeroStyle.whale,
    this.heroImage,
    this.useReadingFontForGreeting = false,
    this.showConnectedSubtitle = true,
    this.suggestionsDisplay = ThemeSuggestionsDisplay.expanded,
    this.heroGlyph,
    this.heroScale = 1.0,
    this.greeting,
    this.subtitle,
  });

  final ThemeEmptyLayout layout;
  final ThemeHeroStyle heroStyle;
  final String? heroImage;
  final bool useReadingFontForGreeting;
  final bool showConnectedSubtitle;
  final ThemeSuggestionsDisplay suggestionsDisplay;

  /// The 1 to 4 characters drawn by the glyph and seal hero styles.
  final String? heroGlyph;
  final double heroScale;
  final ThemeLocalizedText? greeting;
  final ThemeLocalizedText? subtitle;

  static const _keys = {
    'layout',
    'heroStyle',
    'heroImage',
    'useReadingFontForGreeting',
    'showConnectedSubtitle',
    'suggestionsDisplay',
    'heroGlyph',
    'heroScale',
    'greeting',
    'subtitle',
  };

  factory ThemeEmptyStateSpec.parse(Object? raw) {
    if (raw == null) return const ThemeEmptyStateSpec();
    if (raw is! Map) throw const FormatException('emptyState must be an object');
    for (final key in raw.keys) {
      if (key is! String || !_keys.contains(key)) {
        throw FormatException('emptyState.$key is not supported');
      }
    }
    T pick<T extends Enum>(String key, List<T> values, T fallback) {
      final v = raw[key];
      if (v == null) return fallback;
      final hit = values.asNameMap()[v];
      if (hit == null) throw FormatException('emptyState.$key is invalid');
      return hit;
    }

    final heroImage = _imageAsset(raw['heroImage'], 'emptyState.heroImage');
    final useReading = raw['useReadingFontForGreeting'];
    if (useReading != null && useReading is! bool) {
      throw const FormatException('emptyState.useReadingFontForGreeting must be a boolean');
    }
    final showSubtitle = raw['showConnectedSubtitle'];
    if (showSubtitle != null && showSubtitle is! bool) {
      throw const FormatException('emptyState.showConnectedSubtitle must be a boolean');
    }
    String? heroGlyph;
    if (raw['heroGlyph'] != null) {
      if (!_nonBlankText(raw['heroGlyph'], 4)) {
        throw const FormatException('emptyState.heroGlyph must be 1 to 4 characters');
      }
      heroGlyph = raw['heroGlyph'] as String;
    }
    var heroScale = 1.0;
    if (raw['heroScale'] != null) {
      final v = raw['heroScale'];
      if (v is! num || !v.isFinite || v < 0.6 || v > 2.0) {
        throw const FormatException('emptyState.heroScale must be between 0.6 and 2.0');
      }
      heroScale = v.toDouble();
    }

    final heroStyle = pick('heroStyle', ThemeHeroStyle.values, ThemeHeroStyle.whale);
    if (heroStyle == ThemeHeroStyle.customImage && heroImage == null) {
      throw const FormatException('emptyState.heroImage is required when heroStyle is customImage');
    }
    if ((heroStyle == ThemeHeroStyle.glyph || heroStyle == ThemeHeroStyle.seal) && heroGlyph == null) {
      throw const FormatException('emptyState.heroGlyph is required when heroStyle is glyph or seal');
    }

    return ThemeEmptyStateSpec(
      layout: pick('layout', ThemeEmptyLayout.values, ThemeEmptyLayout.centered),
      heroStyle: heroStyle,
      heroImage: heroImage,
      useReadingFontForGreeting: (useReading as bool?) ?? false,
      showConnectedSubtitle: (showSubtitle as bool?) ?? true,
      suggestionsDisplay: pick('suggestionsDisplay', ThemeSuggestionsDisplay.values, ThemeSuggestionsDisplay.expanded),
      heroGlyph: heroGlyph,
      heroScale: heroScale,
      greeting: ThemeLocalizedText.parse(raw['greeting'], 'emptyState.greeting', 40),
      subtitle: ThemeLocalizedText.parse(raw['subtitle'], 'emptyState.subtitle', 60),
    );
  }

  /// Nullable fields take a getter so they can be set back to null.
  ThemeEmptyStateSpec copyWith({
    ThemeEmptyLayout? layout,
    ThemeHeroStyle? heroStyle,
    ValueGetter<String?>? heroImage,
    bool? useReadingFontForGreeting,
    bool? showConnectedSubtitle,
    ThemeSuggestionsDisplay? suggestionsDisplay,
    ValueGetter<String?>? heroGlyph,
    double? heroScale,
    ValueGetter<ThemeLocalizedText?>? greeting,
    ValueGetter<ThemeLocalizedText?>? subtitle,
  }) => ThemeEmptyStateSpec(
    layout: layout ?? this.layout,
    heroStyle: heroStyle ?? this.heroStyle,
    heroImage: heroImage != null ? heroImage() : this.heroImage,
    useReadingFontForGreeting: useReadingFontForGreeting ?? this.useReadingFontForGreeting,
    showConnectedSubtitle: showConnectedSubtitle ?? this.showConnectedSubtitle,
    suggestionsDisplay: suggestionsDisplay ?? this.suggestionsDisplay,
    heroGlyph: heroGlyph != null ? heroGlyph() : this.heroGlyph,
    heroScale: heroScale ?? this.heroScale,
    greeting: greeting != null ? greeting() : this.greeting,
    subtitle: subtitle != null ? subtitle() : this.subtitle,
  );

  Map<String, Object?> toJson() => {
    if (layout != ThemeEmptyLayout.centered) 'layout': layout.name,
    if (heroStyle != ThemeHeroStyle.whale) 'heroStyle': heroStyle.name,
    if (heroImage != null) 'heroImage': heroImage,
    if (useReadingFontForGreeting) 'useReadingFontForGreeting': true,
    if (!showConnectedSubtitle) 'showConnectedSubtitle': false,
    if (suggestionsDisplay != ThemeSuggestionsDisplay.expanded) 'suggestionsDisplay': suggestionsDisplay.name,
    if (heroGlyph != null) 'heroGlyph': heroGlyph,
    if (heroScale != 1.0) 'heroScale': heroScale,
    if (greeting != null) 'greeting': greeting!.toJson(),
    if (subtitle != null) 'subtitle': subtitle!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is ThemeEmptyStateSpec &&
      other.layout == layout &&
      other.heroStyle == heroStyle &&
      other.heroImage == heroImage &&
      other.useReadingFontForGreeting == useReadingFontForGreeting &&
      other.showConnectedSubtitle == showConnectedSubtitle &&
      other.suggestionsDisplay == suggestionsDisplay &&
      other.heroGlyph == heroGlyph &&
      other.heroScale == heroScale &&
      other.greeting == greeting &&
      other.subtitle == subtitle;

  @override
  int get hashCode => Object.hash(
    layout,
    heroStyle,
    heroImage,
    useReadingFontForGreeting,
    showConnectedSubtitle,
    suggestionsDisplay,
    heroGlyph,
    heroScale,
    greeting,
    subtitle,
  );
}

