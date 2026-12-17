import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The last searches that led somewhere, newest first ([limit] at most), kept
/// in `settings_search.recent`.
class RecentSearches extends Notifier<List<String>> {
  static const key = 'settings_search.recent';
  static const limit = 5;

  @override
  List<String> build() {
    unawaited(_load());
    return const [];
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(key);
    if (stored != null && state.isEmpty) state = stored.take(limit).toList();
  }

  Future<void> add(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    state = [q, ...state.where((s) => s != q)].take(limit).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(key, state);
  }
}

final recentSearchesProvider = NotifierProvider<RecentSearches, List<String>>(RecentSearches.new);
