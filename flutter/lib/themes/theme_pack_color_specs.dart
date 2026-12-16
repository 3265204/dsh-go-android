part of './theme_pack.dart';

/// Short copy a pack supplies itself. Packs only carry zh and en, so every
/// other locale reads zh first.
@immutable
class ThemeLocalizedText {
  const ThemeLocalizedText({this.zh, this.en});

  final String? zh;
  final String? en;

  String? resolve(String? languageCode) => languageCode == 'en' ? (en ?? zh) : (zh ?? en);

  static ThemeLocalizedText? parse(Object? raw, String path, int maxRunes) {
    if (raw == null) return null;
    if (raw is! Map) throw FormatException('$path must be an object');
    for (final key in raw.keys) {
      if (key != 'zh' && key != 'en') throw FormatException('$path.$key is not supported');
    }
    String? text(String key) {
      final v = raw[key];
      if (v == null) return null;
      if (!_nonBlankText(v, maxRunes)) throw FormatException('$path.$key must be non-empty up to $maxRunes chars');
      return v as String;
    }

    final parsed = ThemeLocalizedText(zh: text('zh'), en: text('en'));
    if (parsed.zh == null && parsed.en == null) throw FormatException('$path needs zh or en');
    return parsed;
  }

  Map<String, Object?> toJson() => {if (zh != null) 'zh': zh, if (en != null) 'en': en};

  @override
  bool operator ==(Object other) => other is ThemeLocalizedText && other.zh == zh && other.en == en;

  @override
  int get hashCode => Object.hash(zh, en);
}

@immutable
class ThemeColorOverrides {
  const ThemeColorOverrides({
    this.backdropTop,
    this.backdropBottom,
    this.glowPrimary,
    this.glowSecondary,
    this.surface,
    this.onSurface,
    this.onSurfaceVariant,
    this.outline,
    this.outlineVariant,
    this.primary,
    this.onPrimary,
    this.primaryContainer,
    this.onPrimaryContainer,
    this.userBubble,
    this.onUserBubble,
    this.assistantBubble,
    this.onAssistantBubble,
    this.codeWellBg,
    this.codeWellHeader,
    this.codeWellFg,
    this.codeWellBorder,
    this.link,
    this.heading,
    this.rule,
    this.userBubbleBorder,
    this.assistantBorder,
    this.composerFill,
    this.composerBorder,
    this.sendButton,
    this.onSendButton,
    this.inlineCodeBg,
    this.inlineCodeFg,
    this.patternInk,
    this.cardFill,
    this.chromeFill,
    this.sheetFill,
    this.hairline,
    this.textTertiary,
    this.success,
    this.warning,
    this.danger,
    this.info,
    this.syntaxKeyword,
    this.syntaxString,
    this.syntaxNumber,
    this.syntaxComment,
    this.syntaxFunction,
    this.syntaxType,
  });

  ThemeColorOverrides._of(Map<String, int?> t)
    : this(
        backdropTop: t['backdropTop'],
        backdropBottom: t['backdropBottom'],
        glowPrimary: t['glowPrimary'],
        glowSecondary: t['glowSecondary'],
        surface: t['surface'],
        onSurface: t['onSurface'],
        onSurfaceVariant: t['onSurfaceVariant'],
        outline: t['outline'],
        outlineVariant: t['outlineVariant'],
        primary: t['primary'],
        onPrimary: t['onPrimary'],
        primaryContainer: t['primaryContainer'],
        onPrimaryContainer: t['onPrimaryContainer'],
        userBubble: t['userBubble'],
        onUserBubble: t['onUserBubble'],
        assistantBubble: t['assistantBubble'],
        onAssistantBubble: t['onAssistantBubble'],
        codeWellBg: t['codeWellBg'],
        codeWellHeader: t['codeWellHeader'],
        codeWellFg: t['codeWellFg'],
        codeWellBorder: t['codeWellBorder'],
        link: t['link'],
        heading: t['heading'],
        rule: t['rule'],
        userBubbleBorder: t['userBubbleBorder'],
        assistantBorder: t['assistantBorder'],
        composerFill: t['composerFill'],
        composerBorder: t['composerBorder'],
        sendButton: t['sendButton'],
        onSendButton: t['onSendButton'],
        inlineCodeBg: t['inlineCodeBg'],
        inlineCodeFg: t['inlineCodeFg'],
        patternInk: t['patternInk'],
        cardFill: t['cardFill'],
        chromeFill: t['chromeFill'],
        sheetFill: t['sheetFill'],
        hairline: t['hairline'],
        textTertiary: t['textTertiary'],
        success: t['success'],
        warning: t['warning'],
        danger: t['danger'],
        info: t['info'],
        syntaxKeyword: t['syntaxKeyword'],
        syntaxString: t['syntaxString'],
        syntaxNumber: t['syntaxNumber'],
        syntaxComment: t['syntaxComment'],
        syntaxFunction: t['syntaxFunction'],
        syntaxType: t['syntaxType'],
      );

  final int? backdropTop;
  final int? backdropBottom;
  final int? glowPrimary;
  final int? glowSecondary;
  final int? surface;
  final int? onSurface;
  final int? onSurfaceVariant;
  final int? outline;
  final int? outlineVariant;
  final int? primary;
  final int? onPrimary;
  final int? primaryContainer;
  final int? onPrimaryContainer;
  final int? userBubble;
  final int? onUserBubble;
  final int? assistantBubble;
  final int? onAssistantBubble;
  final int? codeWellBg;
  final int? codeWellHeader;
  final int? codeWellFg;
  final int? codeWellBorder;
  final int? link;
  final int? heading;
  final int? rule;
  final int? userBubbleBorder;
  final int? assistantBorder;
  final int? composerFill;
  final int? composerBorder;
  final int? sendButton;
  final int? onSendButton;
  final int? inlineCodeBg;
  final int? inlineCodeFg;
  final int? patternInk;
  final int? cardFill;
  final int? chromeFill;
  final int? sheetFill;
  final int? hairline;
  final int? textTertiary;
  final int? success;
  final int? warning;
  final int? danger;
  final int? info;
  final int? syntaxKeyword;
  final int? syntaxString;
  final int? syntaxNumber;
  final int? syntaxComment;
  final int? syntaxFunction;
  final int? syntaxType;

  /// Every token's JSON key. [_values] lists the fields in this same order.
  static const List<String> tokenKeys = [
    'backdropTop',
    'backdropBottom',
    'glowPrimary',
    'glowSecondary',
    'surface',
    'onSurface',
    'onSurfaceVariant',
    'outline',
    'outlineVariant',
    'primary',
    'onPrimary',
    'primaryContainer',
    'onPrimaryContainer',
    'userBubble',
    'onUserBubble',
    'assistantBubble',
    'onAssistantBubble',
    'codeWellBg',
    'codeWellHeader',
    'codeWellFg',
    'codeWellBorder',
    'link',
    'heading',
    'rule',
    'userBubbleBorder',
    'assistantBorder',
    'composerFill',
    'composerBorder',
    'sendButton',
    'onSendButton',
    'inlineCodeBg',
    'inlineCodeFg',
    'patternInk',
    'cardFill',
    'chromeFill',
    'sheetFill',
    'hairline',
    'textTertiary',
    'success',
    'warning',
    'danger',
    'info',
    'syntaxKeyword',
    'syntaxString',
    'syntaxNumber',
    'syntaxComment',
    'syntaxFunction',
    'syntaxType',
  ];

  List<int?> get _values => [
    backdropTop,
    backdropBottom,
    glowPrimary,
    glowSecondary,
    surface,
    onSurface,
    onSurfaceVariant,
    outline,
    outlineVariant,
    primary,
    onPrimary,
    primaryContainer,
    onPrimaryContainer,
    userBubble,
    onUserBubble,
    assistantBubble,
    onAssistantBubble,
    codeWellBg,
    codeWellHeader,
    codeWellFg,
    codeWellBorder,
    link,
    heading,
    rule,
    userBubbleBorder,
    assistantBorder,
    composerFill,
    composerBorder,
    sendButton,
    onSendButton,
    inlineCodeBg,
    inlineCodeFg,
    patternInk,
    cardFill,
    chromeFill,
    sheetFill,
    hairline,
    textTertiary,
    success,
    warning,
    danger,
    info,
    syntaxKeyword,
    syntaxString,
    syntaxNumber,
    syntaxComment,
    syntaxFunction,
    syntaxType,
  ];

  bool get isEmpty => _values.every((v) => v == null);

  /// The ARGB value of the token with this JSON key, or null when it is unset.
  int? operator [](String key) {
    final index = tokenKeys.indexOf(key);
    return index < 0 ? null : _values[index];
  }

  /// A copy with one token replaced; a null [argb] clears it.
  ThemeColorOverrides withToken(String key, int? argb) {
    assert(tokenKeys.contains(key), '$key is not a color token');
    final values = _values;
    return ThemeColorOverrides._of({for (var i = 0; i < tokenKeys.length; i++) tokenKeys[i]: values[i], key: argb});
  }

  factory ThemeColorOverrides.parse(Object? raw, String path) {
    if (raw == null) return const ThemeColorOverrides();
    if (raw is! Map) throw FormatException('$path must be an object');
    for (final key in raw.keys) {
      if (key is! String || !tokenKeys.contains(key)) {
        throw FormatException('$path.$key is not a supported color token');
      }
    }
    int? color(String key) {
      final value = raw[key];
      if (value == null) return null;
      final parsed = parseThemeHexColor(value);
      if (parsed == null) throw FormatException('$path.$key must be #RRGGBB or #AARRGGBB');
      return parsed;
    }

    return ThemeColorOverrides._of({for (final key in tokenKeys) key: color(key)});
  }

  Map<String, Object?> toJson() {
    final values = _values;
    return {
      for (var i = 0; i < tokenKeys.length; i++)
        if (values[i] != null) tokenKeys[i]: formatThemeHexColor(values[i]!),
    };
  }

  @override
  bool operator ==(Object other) => other is ThemeColorOverrides && listEquals(other._values, _values);

  @override
  int get hashCode => Object.hashAll(_values);
}

@immutable
class ThemePaletteSpec {
  const ThemePaletteSpec({
    this.seed = 0xFF4B67B4,
    this.seedDark,
    this.tintHue,
    this.tintChroma = 1.0,
    this.glowOpacity = 1.0,
    this.light = const ThemeColorOverrides(),
    this.dark = const ThemeColorOverrides(),
  });

  final int seed;
  final int? seedDark;
  final double? tintHue;
  final double tintChroma;
  final double glowOpacity;
  final ThemeColorOverrides light;
  final ThemeColorOverrides dark;

  static const _keys = {'seed', 'seedDark', 'tintHue', 'tintChroma', 'glowOpacity', 'light', 'dark'};

  factory ThemePaletteSpec.parse(Object? raw) {
    if (raw == null) return const ThemePaletteSpec();
    if (raw is! Map) throw const FormatException('palette must be an object');
    for (final key in raw.keys) {
      if (key is! String || !_keys.contains(key)) {
        throw FormatException('palette.$key is not supported');
      }
    }
    final seed = raw['seed'] == null ? 0xFF4B67B4 : parseThemeHexColor(raw['seed']);
    if (seed == null) throw const FormatException('palette.seed must be #RRGGBB');
    int? seedDark;
    if (raw['seedDark'] != null) {
      seedDark = parseThemeHexColor(raw['seedDark']);
      if (seedDark == null) throw const FormatException('palette.seedDark must be #RRGGBB');
    }
    double? tintHue;
    if (raw['tintHue'] != null) {
      final v = raw['tintHue'];
      if (v is! num || !v.isFinite || v < 0 || v > 360) {
        throw const FormatException('palette.tintHue must be between 0 and 360');
      }
      tintHue = v.toDouble();
    }
    var tintChroma = 1.0;
    if (raw['tintChroma'] != null) {
      final v = raw['tintChroma'];
      if (v is! num || !v.isFinite || v < 0 || v > 2) {
        throw const FormatException('palette.tintChroma must be between 0 and 2');
      }
      tintChroma = v.toDouble();
    }
    var glowOpacity = 1.0;
    if (raw['glowOpacity'] != null) {
      final v = raw['glowOpacity'];
      if (v is! num || !v.isFinite || v < 0 || v > 1) {
        throw const FormatException('palette.glowOpacity must be between 0 and 1');
      }
      glowOpacity = v.toDouble();
    }
    return ThemePaletteSpec(
      seed: seed,
      seedDark: seedDark,
      tintHue: tintHue,
      tintChroma: tintChroma,
      glowOpacity: glowOpacity,
      light: ThemeColorOverrides.parse(raw['light'], 'palette.light'),
      dark: ThemeColorOverrides.parse(raw['dark'], 'palette.dark'),
    );
  }

  /// Nullable fields take a getter so they can be set back to null.
  ThemePaletteSpec copyWith({
    int? seed,
    ValueGetter<int?>? seedDark,
    ValueGetter<double?>? tintHue,
    double? tintChroma,
    double? glowOpacity,
    ThemeColorOverrides? light,
    ThemeColorOverrides? dark,
  }) => ThemePaletteSpec(
    seed: seed ?? this.seed,
    seedDark: seedDark != null ? seedDark() : this.seedDark,
    tintHue: tintHue != null ? tintHue() : this.tintHue,
    tintChroma: tintChroma ?? this.tintChroma,
    glowOpacity: glowOpacity ?? this.glowOpacity,
    light: light ?? this.light,
    dark: dark ?? this.dark,
  );

  Map<String, Object?> toJson() => {
    'seed': formatThemeHexColor(seed),
    if (seedDark != null) 'seedDark': formatThemeHexColor(seedDark!),
    if (tintHue != null) 'tintHue': tintHue,
    if (tintChroma != 1.0) 'tintChroma': tintChroma,
    if (glowOpacity != 1.0) 'glowOpacity': glowOpacity,
    if (!light.isEmpty) 'light': light.toJson(),
    if (!dark.isEmpty) 'dark': dark.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is ThemePaletteSpec &&
      other.seed == seed &&
      other.seedDark == seedDark &&
      other.tintHue == tintHue &&
      other.tintChroma == tintChroma &&
      other.glowOpacity == glowOpacity &&
      other.light == light &&
      other.dark == dark;

  @override
  int get hashCode => Object.hash(seed, seedDark, tintHue, tintChroma, glowOpacity, light, dark);
}

