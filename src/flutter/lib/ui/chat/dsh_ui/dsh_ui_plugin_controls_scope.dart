import 'package:flutter/widgets.dart';

import './dsh_ui_plugin_controls_state.dart';

class PluginControlsScope extends InheritedNotifier<PluginDraftController> {
  const PluginControlsScope({super.key, required PluginDraftController controller, required super.child})
    : super(notifier: controller);
  static PluginDraftController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PluginControlsScope>()?.notifier;
}
