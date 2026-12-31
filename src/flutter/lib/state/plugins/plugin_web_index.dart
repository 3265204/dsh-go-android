import 'dart:convert';

typedef PluginPanelSize = ({String name, double height, bool modal});

/// A form can only report its own content size and whether a dialog covers it.
PluginPanelSize? pluginPanelSize(String message, String name) {
  if (message.length > 1024) return null;
  try {
    final value = jsonDecode(message);
    if (value is! Map || value['name'] != name) return null;
    final height = value['height'];
    if (height is! int || height <= 0) return null;
    if (value.containsKey('modal') && value['modal'] is! bool) return null;
    return (name: name, height: height.toDouble().clamp(96, 4096), modal: value['modal'] == true);
  } on FormatException {
    return null;
  }
}

/// Give a dialog the whole available panel and let the WebView handle its scroll.
/// Short forms return vertical drags to the surrounding Flutter list.
({double height, bool scrollable}) pluginPanelLayout(PluginPanelSize? size, String name, double limit) {
  if (size == null || size.name != name) return (height: 184.0.clamp(96, limit), scrollable: true);
  if (size.modal) return (height: limit, scrollable: true);
  final height = size.height + 2;
  return (height: height.clamp(96, limit), scrollable: height > limit);
}

/// The Web client's registered configuration slots and top-level plugin tabs.
/// Neither labels nor package metadata are destinations or executable code.
class PluginWebIndex {
  const PluginWebIndex({this.configs = const {}, this.tabs = const {}, this.items = const {}, this.rows = const {}});

  final Set<String> configs;
  final Map<String, String> tabs;
  final Map<String, String> items;
  final Set<String> rows;

  bool hasRow(String name, String id) => rows.contains('$name#$id');

  static final _control = RegExp(r'[\x00-\x1f\x7f\u202a-\u202e\u2066-\u2069]');

  static bool _valid(Object? value) =>
      value is String && value.isNotEmpty && value.length <= 256 && value.trim() == value && !_control.hasMatch(value);

  static Map<String, String> _labels(List entries, {bool tabs = false}) {
    final labels = <String, String>{};
    final duplicates = <String>{};
    for (final entry in entries) {
      if (entry is! Map) continue;
      final id = entry['id'], label = entry['label'];
      if (id is! String || label is! String || !_valid(id) || !_valid(label) || tabs && id == 'installed') continue;
      if (labels.containsKey(id)) duplicates.add(id);
      if (labels.length < 32) labels[id] = label;
    }
    duplicates.forEach(labels.remove);
    return Map.unmodifiable(labels);
  }

  /// Only a registered package from the current Host may occupy its own page.
  static PluginWebIndex? parse(Object? result, Set<String> enabled) {
    if (result is! String || result.length > 65536) return null;
    try {
      // Android's evaluateJavascript may JSON-quote a string result.
      final raw = jsonDecode(result);
      final value = raw is String ? jsonDecode(raw) : raw;
      if (value is! Map || value['configs'] is! List || value['tabs'] is! List) return null;
      final configs = <String>{};
      for (final name in value['configs'] as List) {
        if (name is String && _valid(name) && enabled.contains(name)) configs.add(name);
      }
      final rows = <String>{};
      if (value['rows'] case final List entries) {
        for (final key in entries.whereType<String>()) {
          final split = key.indexOf('#');
          if (split > 0 && split < key.length - 1 && _valid(key) && enabled.contains(key.substring(0, split))) {
            rows.add(key);
          }
        }
      }
      return PluginWebIndex(
        configs: Set.unmodifiable(configs),
        tabs: _labels(value['tabs'] as List, tabs: true),
        items: value['items'] is List ? _labels(value['items'] as List) : const {},
        rows: Set.unmodifiable(rows),
      );
    } on FormatException {
      return null;
    }
  }
}
