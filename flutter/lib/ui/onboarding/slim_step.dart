import 'package:material_ui/material_ui.dart';

/// Slim-mode feature picking is gone with the optional features themselves.
/// Kept as a transparent step so existing onboarding state still advances.
class SlimStepPage extends StatefulWidget {
  const SlimStepPage({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<SlimStepPage> createState() => _SlimStepPageState();
}

class _SlimStepPageState extends State<SlimStepPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onDone();
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
