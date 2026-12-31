import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xml/xml.dart';

import '../common/display_image.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import './official_connectors.dart' show OfficialConnector;

/// The locally bundled artwork from DSH Web is also the last resort for
/// missing or unreadable package art. Asset names never come from a plugin.
enum PluginArtwork {
  plugin('plugin'),
  component('subagent'),
  search('web-search'),
  loop('agent-loop'),
  terminal('shell');

  const PluginArtwork(this.asset);
  final String asset;

  static PluginArtwork builtin(String id) => switch (id) {
    'subagent' => component,
    'web-search' => search,
    'agent-loop' => loop,
    'shell' => terminal,
    _ => plugin,
  };
}

/// Inline icons come from DSH's display metadata. Render SVG as vector
/// paths, without a WebView, an external document or embedded media.
class PluginAvatar extends StatelessWidget {
  const PluginAvatar({
    super.key,
    required this.name,
    this.title,
    this.icon,
    this.size = 40,
    this.artwork = PluginArtwork.plugin,
  });

  final String name;
  final String? title;
  final String? icon;
  final double size;
  final PluginArtwork artwork;

  // dsh-app-boot admits at most 256 KiB per installed package icon.
  static const _limit = 256 * 1024;
  static final _media = RegExp(r'^data:image/(?:png|jpeg|webp|svg\+xml);base64,');
  static final _decoded = <String, Uint8List?>{};

  static Uint8List? _bytes(String source) {
    if (source.length > ((_limit + 2) ~/ 3) * 4 + 32 || !_media.hasMatch(source)) return null;
    if (_decoded.containsKey(source)) return _decoded[source];
    if (_decoded.length >= 48) _decoded.remove(_decoded.keys.first);
    return _decoded.putIfAbsent(source, () {
      try {
        final bytes = base64Decode(source.substring(source.indexOf(',') + 1));
        if (bytes.isEmpty || bytes.length > _limit) return null;
        if (source.startsWith('data:image/svg+xml;') && !_staticSvg(bytes)) return null;
        return bytes;
      } on FormatException {
        return null;
      } on XmlException {
        return null;
      }
    });
  }

  static bool _staticSvg(Uint8List bytes) {
    final xml = utf8.decode(bytes);
    if (xml.contains('<!DOCTYPE')) return false;
    final doc = XmlDocument.parse(xml);
    if (doc.rootElement.localName != 'svg') return false;
    for (final element in doc.descendants.whereType<XmlElement>()) {
      if (const {'image', 'script', 'foreignObject', 'use'}.contains(element.localName)) return false;
      for (final attr in element.attributes) {
        if (attr.localName.startsWith('on') || attr.localName == 'href' && !attr.value.startsWith('#')) return false;
      }
    }
    return true;
  }

  Widget _fallback(BuildContext context) {
    final connector = OfficialConnector.values.where((c) => c.packageName == name).firstOrNull;
    if (connector != null && artwork == PluginArtwork.plugin) {
      return ColoredBox(
        color: Colors.white,
        child: Image.asset(connector.mark, fit: BoxFit.contain),
      );
    }
    return SvgPicture.asset(
      'assets/plugins/${artwork.asset}.svg',
      width: size,
      height: size,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => Icon(AppIcons.plugin, size: size * .68, color: Theme.of(context).colorScheme.primary),
    );
  }

  @override
  Widget build(BuildContext context) {
    final source = icon;
    final bytes = source == null ? null : _bytes(source);
    Widget image;
    if (bytes != null && source!.startsWith('data:image/svg+xml;')) {
      image = SvgPicture.memory(
        bytes,
        width: size,
        height: size,
        excludeFromSemantics: true,
        errorBuilder: (context, _, _) => _fallback(context),
      );
    } else if (bytes != null || source != null && source.startsWith('https://')) {
      image = Image(
        image: imageForDisplay(
          bytes == null ? NetworkImage(source!) : MemoryImage(bytes),
          width: size,
          height: size,
          pixelRatio: MediaQuery.devicePixelRatioOf(context),
        ),
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        errorBuilder: (context, _, _) => _fallback(context),
        frameBuilder: (context, child, frame, sync) => frame == null && !sync ? _fallback(context) : child,
      );
    } else {
      image = _fallback(context);
    }
    return Semantics(
      image: true,
      label: title ?? name,
      child: SizedBox.square(
        dimension: size,
        child: ClipPath(
          clipper: ShapeBorderClipper(shape: roundedBorder(size * .24)),
          child: image,
        ),
      ),
    );
  }
}
