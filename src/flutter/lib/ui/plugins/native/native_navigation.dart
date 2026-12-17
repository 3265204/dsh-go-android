import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../plugins/native/native_model.dart';

typedef NativePageOpener = Future<void> Function(BuildContext, WidgetRef, String, {String? sessionId});
typedef NativePanelOpener = Future<void> Function(BuildContext, NativePanel, {String? sessionId});

/// Plugin tap handling knows navigation contracts, not the widgets that implement them.
class NativeNavigation {
  const NativeNavigation({required this.page, required this.panel});

  final NativePageOpener page;
  final NativePanelOpener panel;
}

final nativeNavigationProvider = Provider<NativeNavigation>(
  (ref) => const NativeNavigation(page: _ignorePage, panel: _ignorePanel),
);

Future<void> _ignorePage(BuildContext context, WidgetRef ref, String id, {String? sessionId}) async {}
Future<void> _ignorePanel(BuildContext context, NativePanel panel, {String? sessionId}) async {}
