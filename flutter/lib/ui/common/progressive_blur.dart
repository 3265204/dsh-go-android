import 'package:material_ui/material_ui.dart';

/// Retained as a layout-preserving surface hook. Material You uses a solid
/// surface here, so no shader or backdrop filter is loaded.
class ProgressiveBlur extends StatelessWidget {
  const ProgressiveBlur({
    super.key,
    required this.direction,
    required this.height,
    this.maxSigma = 8,
    this.layers = maxFallbackLayers,
    this.intensity = 1,
    this.occludedEdge = 0,
    this.enabled = true,
    this.child,
  });

  static const maxFallbackLayers = 7;

  final AxisDirection direction;
  final double height;
  final double maxSigma;
  final int layers;
  final double intensity;
  final double occludedEdge;
  final bool enabled;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final inner = child;
    if (inner == null) return const SizedBox.shrink();
    return Stack(fit: StackFit.passthrough, children: [inner]);
  }
}
