import 'package:flutter/foundation.dart';

part 'theme_pack_enums.dart';
part 'theme_pack_color_specs.dart';
part 'theme_pack_layout_specs.dart';

// Declarative theme pack model (schema 1).
// Lives outside ui/ so state/, workshop/ and validators can import it without
// crossing the ui/ dependency boundary.

@immutable
class ThemePack {
  const ThemePack({
    required this.id,
    required this.name,
    this.titleZh,
    this.titleEn,
    this.description = '',
    this.tags = const [],
    this.author,
    this.license,
    this.source,
    this.palette = const ThemePaletteSpec(),
    this.surfaces = const ThemeSurfaceSpec(),
    this.typography = const ThemeTypographySpec(),
    this.shapes = const ThemeShapeSpec(),
    this.components = const ThemeComponentSpec(),
    this.emptyState = const ThemeEmptyStateSpec(),
    this.folderPath,
    this.assetRevision = 0,
  });

  final String id;
  final String name;
  final String? titleZh;
  final String? titleEn;
  final String description;
  final List<String> tags;
  final String? author;
  final String? license;
  final String? source;
  final ThemePaletteSpec palette;
  final ThemeSurfaceSpec surfaces;
  final ThemeTypographySpec typography;
  final ThemeShapeSpec shapes;
  final ThemeComponentSpec components;
  final ThemeEmptyStateSpec emptyState;

  /// Local folder path when loaded from disk. Never serialized into theme.json.
  final String? folderPath;

  /// Monotonic disk revision so replaced same-name images reload instead of
  /// hitting stale FileImage cache entries. Never serialized into theme.json.
  final int assetRevision;

  String get publicId => folderPath != null ? publicThemeIdFor(id) : id;

  String displayName([String? languageCode]) {
    if (languageCode == 'en' && titleEn != null && titleEn!.trim().isNotEmpty) {
      return titleEn!.trim();
    }
    if (languageCode == 'zh' && titleZh != null && titleZh!.trim().isNotEmpty) {
      return titleZh!.trim();
    }
    return name;
  }

  Set<String> get referencedImages => {
    if (surfaces.backdropImage != null) surfaces.backdropImage!,
    if (emptyState.heroImage != null) emptyState.heroImage!,
    if (components.assistantAvatar != null) components.assistantAvatar!,
    if (components.userAvatar != null) components.userAvatar!,
  };

  Set<String> get referencedFonts => typography.referencedFontFiles;

  static const _topKeys = {
    'schema',
    'id',
    'name',
    'title',
    'description',
    'tags',
    'author',
    'license',
    'source',
    'palette',
    'surfaces',
    'typography',
    'shapes',
    'components',
    'emptyState',
    'extends',
  };

  static const _sectionKeys = ['palette', 'surfaces', 'typography', 'shapes', 'components', 'emptyState'];

  /// Lays [over] on top of [base]: maps merge key by key, anything else
  /// replaces, and a null value drops the key so it falls back to its default.
  /// A two-language text replaces as a whole: a theme that writes only its
  /// Chinese label should not keep the parent's English one.
  static Object? _mergeJson(Object? base, Object? over) {
    if (base is! Map || over is! Map) return over;
    if (over.isNotEmpty && over.keys.every((key) => key == 'zh' || key == 'en')) return over;
    final merged = <Object?, Object?>{...base};
    for (final entry in over.entries) {
      if (entry.value == null) {
        merged.remove(entry.key);
      } else {
        merged[entry.key] = _mergeJson(merged[entry.key], entry.value);
      }
    }
    return merged;
  }

  /// Flattens `extends` so a parsed pack never depends on which built-ins the
  /// reading app (or the Workshop) ships. Only the look is inherited, never
  /// the built-in's id, name or other metadata.
  static Map<String, Object?> _resolveExtends(Map<String, Object?> raw) {
    final parent = raw['extends'];
    final base = parent is String ? builtInById(parent)?.toJson() : null;
    if (base == null) throw const FormatException('theme.json extends must name a built-in theme');
    final sections = _mergeJson(
      {
        for (final key in _sectionKeys)
          if (base[key] != null) key: base[key],
      },
      {
        for (final key in _sectionKeys)
          if (raw.containsKey(key)) key: raw[key],
      },
    ) as Map;
    return {
      for (final entry in raw.entries)
        if (entry.key != 'extends' && !_sectionKeys.contains(entry.key)) entry.key: entry.value,
      for (final entry in sections.entries) entry.key as String: entry.value,
    };
  }

  factory ThemePack.parse(Map<String, Object?> input, {String? folderPath}) {
    for (final key in input.keys) {
      if (!_topKeys.contains(key)) {
        throw FormatException('Unknown theme.json field: $key');
      }
    }
    final raw = input['extends'] == null ? input : _resolveExtends(input);
    if (raw['schema'] != 1) {
      throw const FormatException('theme.json schema must be 1');
    }
    final rawId = raw['id'];
    if (!isValidThemeId(rawId)) {
      throw const FormatException('theme.json id must be lower-case kebab-case up to 40 chars');
    }
    final name = raw['name'];
    if (!_nonBlankText(name, 120)) {
      throw const FormatException('theme.json name must be non-empty up to 120 chars');
    }

    String? titleZh;
    String? titleEn;
    if (raw['title'] != null) {
      final t = raw['title'];
      if (t is! Map) throw const FormatException('theme.json title must be an object');
      for (final k in t.keys) {
        if (k != 'zh' && k != 'en') throw FormatException('theme.json title.$k is not supported');
      }
      if (t['zh'] != null) {
        if (!_nonBlankText(t['zh'], 120)) throw const FormatException('theme.json title.zh is invalid');
        titleZh = t['zh'] as String;
      }
      if (t['en'] != null) {
        if (!_nonBlankText(t['en'], 120)) throw const FormatException('theme.json title.en is invalid');
        titleEn = t['en'] as String;
      }
    }

    var description = '';
    if (raw['description'] != null && raw['description'] != '') {
      if (!_nonBlankText(raw['description'], 512)) {
        throw const FormatException('theme.json description is invalid');
      }
      description = raw['description'] as String;
    }

    var tags = const <String>[];
    if (raw['tags'] != null) {
      final list = raw['tags'];
      if (list is! List || list.length > 8) {
        throw const FormatException('theme.json tags must be a list of up to 8 strings');
      }
      final checked = <String>[];
      for (final item in list) {
        if (!_nonBlankText(item, 32)) throw const FormatException('theme.json tag is invalid');
        checked.add(item as String);
      }
      if (checked.toSet().length != checked.length) {
        throw const FormatException('theme.json tags must be unique');
      }
      tags = List.unmodifiable(checked);
    }

    String? optionalMeta(String key, int cap) {
      final v = raw[key];
      if (v == null) return null;
      if (!_nonBlankText(v, cap)) throw FormatException('theme.json $key is invalid');
      return v as String;
    }

    final author = optionalMeta('author', 256);
    final license = optionalMeta('license', 100);
    final source = optionalMeta('source', 2048);
    if (source != null) {
      final uri = Uri.tryParse(source);
      if (RegExp(r'\s').hasMatch(source) ||
          uri == null ||
          uri.scheme != 'https' ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty) {
        throw const FormatException('theme.json source must be a valid https URL');
      }
    }

    return ThemePack(
      id: rawId as String,
      name: name as String,
      titleZh: titleZh,
      titleEn: titleEn,
      description: description,
      tags: tags,
      author: author,
      license: license,
      source: source,
      palette: ThemePaletteSpec.parse(raw['palette']),
      surfaces: ThemeSurfaceSpec.parse(raw['surfaces']),
      typography: ThemeTypographySpec.parse(raw['typography']),
      shapes: ThemeShapeSpec.parse(raw['shapes']),
      components: ThemeComponentSpec.parse(raw['components']),
      emptyState: ThemeEmptyStateSpec.parse(raw['emptyState']),
      folderPath: folderPath,
    );
  }

  ThemePack copyWith({
    String? id,
    String? name,
    String? titleZh,
    String? titleEn,
    String? description,
    List<String>? tags,
    String? author,
    String? license,
    String? source,
    ThemePaletteSpec? palette,
    ThemeSurfaceSpec? surfaces,
    ThemeTypographySpec? typography,
    ThemeShapeSpec? shapes,
    ThemeComponentSpec? components,
    ThemeEmptyStateSpec? emptyState,
    String? folderPath,
    int? assetRevision,
  }) => ThemePack(
    id: id ?? this.id,
    name: name ?? this.name,
    titleZh: titleZh ?? this.titleZh,
    titleEn: titleEn ?? this.titleEn,
    description: description ?? this.description,
    tags: tags ?? this.tags,
    author: author ?? this.author,
    license: license ?? this.license,
    source: source ?? this.source,
    palette: palette ?? this.palette,
    surfaces: surfaces ?? this.surfaces,
    typography: typography ?? this.typography,
    shapes: shapes ?? this.shapes,
    components: components ?? this.components,
    emptyState: emptyState ?? this.emptyState,
    folderPath: folderPath ?? this.folderPath,
    assetRevision: assetRevision ?? this.assetRevision,
  );

  Map<String, Object?> toJson() => {
    'schema': 1,
    'id': id,
    'name': name,
    if (titleZh != null || titleEn != null)
      'title': {if (titleZh != null) 'zh': titleZh, if (titleEn != null) 'en': titleEn},
    if (description.isNotEmpty) 'description': description,
    if (tags.isNotEmpty) 'tags': tags,
    if (author != null) 'author': author,
    if (license != null) 'license': license,
    if (source != null) 'source': source,
    'palette': palette.toJson(),
    'surfaces': surfaces.toJson(),
    if (typography.toJson().isNotEmpty) 'typography': typography.toJson(),
    if (shapes.toJson().isNotEmpty) 'shapes': shapes.toJson(),
    if (components.toJson().isNotEmpty) 'components': components.toJson(),
    if (emptyState.toJson().isNotEmpty) 'emptyState': emptyState.toJson(),
  };

  /// Internal base style for the theme studio. It is not a selectable built-in theme.
  static const paper = ThemePack(
    id: 'paper',
    name: '纸墨书卷',
    titleZh: '纸墨书卷',
    titleEn: 'Paper & Ink',
    description: '宣纸的细颗粒、朱砂印章、宋体长文和书页间的三点分隔。',
    tags: ['纸墨', '阅读', '衬线'],
    palette: ThemePaletteSpec(
      seed: 0xFFA14732,
      seedDark: 0xFFE4A58C,
      tintHue: 74,
      tintChroma: 0.30,
      glowOpacity: 0.0,
      light: ThemeColorOverrides(
        backdropTop: 0xFFF7F4EC,
        backdropBottom: 0xFFF3EEE2,
        surface: 0xFFF7F4EC,
        onSurface: 0xFF1F1D19,
        onSurfaceVariant: 0xFF5A544B,
        textTertiary: 0xFF7D7467,
        outlineVariant: 0xFFDDD6C8,
        heading: 0xFF2B221C,
        link: 0xFF33577A,
        rule: 0xFFA14732,
        userBubble: 0xFFEAE3D4,
        onUserBubble: 0xFF1F1E1B,
        userBubbleBorder: 0xFFD9CFBD,
        composerFill: 0xFFFBF8F1,
        composerBorder: 0xFFD6CEC0,
        codeWellBg: 0xFFEFEBE1,
        codeWellHeader: 0xFFE7E1D4,
        codeWellFg: 0xFF24211C,
        codeWellBorder: 0xFFD9D1C2,
        inlineCodeBg: 0xFFEDE6D8,
        inlineCodeFg: 0xFF873927,
        syntaxKeyword: 0xFFA14732,
        syntaxString: 0xFF5F6F32,
        syntaxNumber: 0xFF96611A,
        syntaxComment: 0xFF968D7C,
        syntaxFunction: 0xFF2F4F6F,
        syntaxType: 0xFF7A4A63,
        patternInk: 0xFF5A4A3A,
      ),
      dark: ThemeColorOverrides(
        backdropTop: 0xFF181614,
        backdropBottom: 0xFF141210,
        surface: 0xFF181614,
        onSurface: 0xFFECE7DE,
        onSurfaceVariant: 0xFFB4ACA0,
        textTertiary: 0xFF92897D,
        outlineVariant: 0xFF332E29,
        heading: 0xFFF2E7D8,
        rule: 0xFFE4A58C,
        userBubble: 0xFF2F2A25,
        onUserBubble: 0xFFECE9E2,
        userBubbleBorder: 0xFF423B33,
        composerFill: 0xFF211E1A,
        composerBorder: 0xFF3B352E,
        codeWellBg: 0xFF211E1B,
        codeWellHeader: 0xFF282420,
        codeWellFg: 0xFFEAE4DA,
        codeWellBorder: 0xFF3A342E,
        inlineCodeBg: 0xFF2A2521,
        inlineCodeFg: 0xFFE4A58C,
        syntaxKeyword: 0xFFE4A58C,
        syntaxString: 0xFFB5C28A,
        syntaxNumber: 0xFFE0B872,
        syntaxComment: 0xFF7F776B,
        syntaxFunction: 0xFF9DB8D2,
        syntaxType: 0xFFCFA6C0,
        patternInk: 0xFFE8DCC8,
      ),
    ),
    surfaces: ThemeSurfaceSpec(
      preset: ThemeSurfacePreset.paper,
      hairlineWidth: 1.0,
      pattern: ThemeBackdropPattern.grain,
      patternOpacity: 0.05,
    ),
    typography: ThemeTypographySpec(
      readingFont: 'serif',
      headingFont: 'serif',
      readingLineHeight: 1.72,
      readingLetterSpacing: 0.2,
      headingScale: 1.12,
      headingLetterSpacing: 0.6,
      headingWeight: 600,
    ),
    shapes: ThemeShapeSpec(cornerScale: 0.7, borderWidth: 1.0, turnGap: 30.0),
    components: ThemeComponentSpec(
      headerStyle: ThemeHeaderStyle.ghost,
      composerStyle: ThemeComposerStyle.solidPaper,
      sendButtonStyle: ThemeSendButtonStyle.ink,
      sendButtonShape: ThemeSendButtonShape.rounded,
      userBubbleStyle: ThemeUserBubbleStyle.soft,
      assistantStyle: ThemeAssistantStyle.plain,
      useReadingFontForReply: true,
      suggestionCardStyle: ThemeSuggestionCardStyle.paper,
      codeBlockStyle: ThemeCodeBlockStyle.outlined,
      codeHeaderStyle: ThemeCodeHeaderStyle.plain,
      turnDivider: ThemeTurnDivider.dots,
      headingStyle: ThemeHeadingStyle.underline,
      headerTitleFont: ThemeHeaderTitleFont.heading,
      composerHint: ThemeLocalizedText(zh: '落笔…', en: 'Write…'),
    ),
    emptyState: ThemeEmptyStateSpec(
      layout: ThemeEmptyLayout.centered,
      heroStyle: ThemeHeroStyle.seal,
      heroGlyph: '墨',
      useReadingFontForGreeting: true,
      showConnectedSubtitle: false,
      greeting: ThemeLocalizedText(zh: '见字如面', en: 'Pen to paper'),
      suggestionsDisplay: ThemeSuggestionsDisplay.expanded,
    ),
  );

  static const builtIns = <ThemePack>[];

  static ThemePack? builtInById(String? id) {
    if (id == null) return null;
    for (final pack in builtIns) {
      if (pack.id == id) return pack;
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is ThemePack &&
      other.id == id &&
      other.name == name &&
      other.titleZh == titleZh &&
      other.titleEn == titleEn &&
      other.description == description &&
      listEquals(other.tags, tags) &&
      other.author == author &&
      other.license == license &&
      other.source == source &&
      other.palette == palette &&
      other.surfaces == surfaces &&
      other.typography == typography &&
      other.shapes == shapes &&
      other.components == components &&
      other.emptyState == emptyState &&
      other.folderPath == folderPath &&
      other.assetRevision == assetRevision;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    titleZh,
    titleEn,
    description,
    Object.hashAll(tags),
    author,
    license,
    source,
    palette,
    surfaces,
    typography,
    shapes,
    components,
    emptyState,
    folderPath,
    assetRevision,
  );
}
