import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../clipboard/binary_text.dart';
import './attachments.dart';

/// What is in the composer of one conversation and not sent yet.
class ChatDraft {
  const ChatDraft({this.text = '', this.attachments = const [], required this.updatedAt});

  final String text;
  final List<DraftAttachment> attachments;
  final DateTime updatedAt;
}

class DraftState {
  const DraftState({this.drafts = const {}, this.loaded = false});

  /// By session id; `new` is the new-chat screen.
  final Map<String, ChatDraft> drafts;

  /// The saved texts are in (they arrive a moment after launch).
  final bool loaded;
}

/// Composer drafts per conversation. The text of the latest 30 survives a
/// restart; attachments only live as long as the app.
class DraftStore extends Notifier<DraftState> {
  static const preferenceKey = 'chat_drafts_v1';
  static const limit = 30;

  Timer? _write;
  bool _dirty = false;
  Future<void> _writes = Future.value();
  final _forgotten = <String>{};
  Future<void>? _restored;
  // Null once preferences were read; until then, keep even cleared edits.
  Set<String>? _editedBeforeRestore = {};

  @override
  DraftState build() {
    final lifecycle = AppLifecycleListener(
      onHide: () {
        if (_dirty) unawaited(flush());
      },
    );
    ref.onDispose(lifecycle.dispose);
    ref.onDispose(() => _write?.cancel());
    _restored = _restore();
    return const DraftState();
  }

  Future<void> _restore() async {
    final restored = <String, ChatDraft>{};
    var readable = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      readable = true;
      final raw = prefs.getString(preferenceKey);
      if (raw != null) {
        for (final MapEntry(:key, :value) in (jsonDecode(raw) as Map<String, dynamic>).entries) {
          if (value is! Map || value['t'] is! String) continue;
          // A picture pasted as its bytes (#1684) is no one's draft, and put
          // back in the composer it costs the launch: keep what was typed.
          var text = value['t'] as String;
          if (looksLikeBytes(text)) text = typedBeforeBytes(text);
          if (text.isEmpty) continue;
          restored[key] = ChatDraft(text: text, updatedAt: _updatedAt(value['at']));
        }
      }
    } catch (_) {
      // No preferences backend (tests) or an unreadable value: start empty.
    }
    if (!ref.mounted) return;
    if (readable) {
      _editedBeforeRestore?.forEach(restored.remove);
      _editedBeforeRestore = null;
    } else {
      _restored = null;
    }
    // Anything typed before the load finished wins.
    state = DraftState(
      drafts: _latest({...restored, ...state.drafts}..removeWhere((key, _) => _forgotten.contains(key))),
      loaded: true,
    );
  }

  // A missing or out-of-range timestamp should only affect this draft's rank.
  static DateTime _updatedAt(Object? millis) {
    if (millis is int) {
      try {
        return DateTime.fromMillisecondsSinceEpoch(millis);
      } on ArgumentError {
        // Keep the unsent text behind dated drafts.
      }
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  Map<String, ChatDraft> _latest(Map<String, ChatDraft> drafts) {
    final entries = drafts.entries.toList()..sort((a, b) => b.value.updatedAt.compareTo(a.value.updatedAt));
    return Map.unmodifiable(Map.fromEntries(entries.take(limit)));
  }

  /// Empty text and no attachments drops the slot.
  void save(String key, String text, List<DraftAttachment> attachments) {
    if (_forgotten.contains(key)) return;
    final current = state.drafts[key];
    if ((current?.text ?? '') == text && listEquals(current?.attachments ?? const [], attachments)) {
      return;
    }
    _editedBeforeRestore?.add(key);
    final next = {...state.drafts};
    if (text.isEmpty && attachments.isEmpty) {
      next.remove(key);
    } else {
      next[key] = ChatDraft(text: text, attachments: List.unmodifiable(attachments), updatedAt: DateTime.now());
    }
    state = DraftState(drafts: _latest(next), loaded: state.loaded);
    _scheduleWrite();
  }

  /// An explicit clear wins even if the old draft has not loaded yet.
  void clear(String key) {
    if (!state.drafts.containsKey(key) && _editedBeforeRestore?.add(key) == true) {
      _scheduleWrite();
      return;
    }
    save(key, '', const []);
  }

  /// A deleted session cannot regain a draft through a late preferences load
  /// or the outgoing chat screen's save-on-selection/dispose callback.
  void forget(String key) {
    _forgotten.add(key);
    state = DraftState(drafts: Map.unmodifiable({...state.drafts}..remove(key)), loaded: state.loaded);
    _scheduleWrite();
  }

  void _scheduleWrite() {
    _dirty = true;
    _write?.cancel();
    _write = Timer(const Duration(milliseconds: 400), () => unawaited(flush()));
  }

  /// Writes the texts now (also done 400 ms after the last change).
  Future<void> flush() {
    _write?.cancel();
    _write = null;
    // A hide can overlap a timer write. Retry a failed write with the latest text.
    return _writes = _writes.then((_) => _persist());
  }

  Future<void> _persist() async {
    if (!_dirty || !ref.mounted) return;
    // Writing before the saved drafts are in would drop them.
    await _restored;
    if (_restored == null) {
      if (!ref.mounted) return;
      state = DraftState(drafts: state.drafts, loaded: false);
      _restored = _restore();
    }
    await _restored;
    if (!ref.mounted || _editedBeforeRestore != null) return;
    final drafts = state.drafts;
    final json = jsonEncode({
      for (final MapEntry(:key, :value) in drafts.entries)
        if (value.text.isNotEmpty) key: {'t': value.text, 'at': value.updatedAt.millisecondsSinceEpoch},
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted) return;
      if (await prefs.setString(preferenceKey, json) && ref.mounted && identical(drafts, state.drafts)) {
        _dirty = false;
      }
    } catch (_) {}
  }
}

final draftStoreProvider = NotifierProvider<DraftStore, DraftState>(DraftStore.new);
