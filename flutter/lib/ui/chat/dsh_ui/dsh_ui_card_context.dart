import 'package:flutter/widgets.dart';

import './dsh_ui_model.dart' show DshUiNode;

typedef DshUiNodeBuilder = Widget Function(DshUiNode node);

/// Shared card identity for controls that outlive their visible widget.
class DshUiCardIdentity extends InheritedWidget {
  const DshUiCardIdentity({super.key, this.title, this.memoryKey, required super.child});

  final String? title;
  final String? memoryKey;

  @override
  bool updateShouldNotify(DshUiCardIdentity old) => title != old.title || memoryKey != old.memoryKey;
}

String? dshUiCardMemoryKey(BuildContext context) =>
    context.dependOnInheritedWidgetOfExactType<DshUiCardIdentity>()?.memoryKey;
