import 'package:material_ui/material_ui.dart';

/// The primary and alternate actions share an accessible minimum height.
/// Labels can wrap and grow without losing their alignment.
Widget onboardingButton({
  Key? key,
  required String label,
  required VoidCallback? onPressed,
  bool outlined = false,
  Widget? child,
}) {
  const minimumSize = Size(64, 48);
  final content = child ?? Text(label, textAlign: TextAlign.center);
  return outlined
      ? OutlinedButton(
          key: key,
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(minimumSize: minimumSize, alignment: Alignment.center),
          child: content,
        )
      : FilledButton(
          key: key,
          onPressed: onPressed,
          style: FilledButton.styleFrom(minimumSize: minimumSize, alignment: Alignment.center),
          child: content,
        );
}

/// All first-run primary actions share a baseline, including steps without a skip link.
class OnboardingActions extends StatelessWidget {
  const OnboardingActions({super.key, required this.primary, this.secondary});

  static const bottomInset = 20.0;
  static const gap = 6.0;
  static const primaryInset = bottomInset + gap + kMinInteractiveDimension;

  final Widget primary;
  final Widget? secondary;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        primary,
        const SizedBox(height: gap),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
          child: secondary ?? const SizedBox.shrink(),
        ),
      ],
    );
  }
}
