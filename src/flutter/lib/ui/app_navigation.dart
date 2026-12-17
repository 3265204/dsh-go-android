import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';
import '../links/page_links.dart';
import '../state/core/android_features.dart';
import '../state/session/sessions_state.dart';
import './features/all_features_page.dart' show dshWebOpenerProvider;
import './features/feature_catalog.dart';
import './plugins/native/native_panel.dart';
import './plugins/native/native_navigation.dart';
import './settings/index/settings_pages.dart';
import './settings/settings_screen.dart';

/// App composition is the only place plugin and link navigation resolve concrete pages.
const appNativeNavigation = NativeNavigation(page: openNativePage, panel: openNativePanel);

void _navigationToast(BuildContext context, String message) {
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 2)));
}

/// The page for [id] ([pageLinkIds]); [sessionId] is the conversation open in
/// the chat, as 全部功能 passes it.
Widget? pageForId(String id, String? sessionId) {
  if (settingsPageForLink(id, sessionId: sessionId) case final page?) return page;
  if (registeredPageForId(id) case final page?) return page;
  if (!catalogPageLinks.contains(id)) return null;
  for (final section in featureSections) {
    for (final item in section.items) {
      if (item.id != id || item.needsSession || item.action != null) continue;
      return item.native?.call(sessionId);
    }
  }
  return null;
}

/// An app page by its ui.json / 全部功能 id, `new-chat` or `settings`.
Future<void> openNativePage(BuildContext context, WidgetRef ref, String id, {String? sessionId}) async {
  final os = ref.read(operatingSystemProvider);
  // On HarmonyOS, Android's own pages lead to its form of them; with none, say so.
  final page = os == 'ohos' ? SettingsIndex.ohosLink(id) : id;
  if (!ref.read(androidSystemFeaturesProvider) && SettingsIndex.androidOnlyLink(page, ios: os == 'ios')) {
    _navigationToast(context, context.l10n.harmonyPageUnavailable);
    return;
  }
  // A page only HarmonyOS has is no page at all elsewhere.
  if (os != 'ohos' && SettingsIndex.ohosOnlyLink(page)) return;
  final navigator = Navigator.of(context);
  switch (page) {
    case 'new-chat':
      navigator.popUntil((route) => route.isFirst);
      ref.read(currentSessionProvider.notifier).select(null);
      return;
    case 'settings':
      await navigator.push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
      return;
  }
  final item = [for (final section in featureSections) ...section.items].where((i) => i.id == page).firstOrNull;
  if (item == null) {
    // Settings left 全部功能 for 设置; their ids still open the same page.
    if (settingsPageForLink(page, sessionId: sessionId) case final settings? when context.mounted) {
      await navigator.push(MaterialPageRoute<void>(builder: (_) => settings));
    }
    return;
  }
  if (!context.mounted) return;
  if (item.needsSession && sessionId == null) {
    _navigationToast(context, context.l10n.plugslotsNeedsChat);
    return;
  }
  if (item.native case final builder?) {
    await navigator.push(MaterialPageRoute<void>(builder: (_) => builder(sessionId)));
  } else if (item.action case final action?) {
    await Future.sync(() => action(context, ref, sessionId));
  } else if (item.webFor(sessionId) case final target?) {
    ref.read(dshWebOpenerProvider)(context, ref, target);
  }
}
