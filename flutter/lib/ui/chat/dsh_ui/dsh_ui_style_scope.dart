import 'package:flutter/widgets.dart';

import './dsh_ui_model.dart' show DshUiPluginStyle, DshUiView;

/// Charts and other leaves read the inherited style without importing the
/// renderer that builds their parent tree.
class DshUiStyleScope extends InheritedWidget {
  const DshUiStyleScope({super.key, required this.view, required this.style, required super.child});

  final DshUiView view;
  final DshUiPluginStyle? style;

  static DshUiStyleScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DshUiStyleScope>();

  @override
  bool updateShouldNotify(DshUiStyleScope old) => view != old.view || style != old.style;
}
