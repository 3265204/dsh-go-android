import 'package:material_ui/material_ui.dart';

import '../theme/page_transitions.dart';

/// A sequence inside one route. Only a change of [step] plays an entrance:
/// mounting a nested sequence or updating the current step must not replay it.
/// Unlike a cross-fade, the old form, PopScope and lifecycle hooks are gone
/// before the incoming step is painted.
class AppStepTransition extends StatefulWidget {
  const AppStepTransition({super.key, required this.step, required this.child});

  final int step;
  final Widget child;

  @override
  State<AppStepTransition> createState() => _AppStepTransitionState();
}

class _AppStepTransitionState extends State<AppStepTransition> {
  int _direction = 0;

  @override
  void didUpdateWidget(AppStepTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.step != widget.step) _direction = widget.step.compareTo(oldWidget.step);
  }

  @override
  Widget build(BuildContext context) {
    final motion = AppPageMotion.of(context);
    final instant = motion.duration == Duration.zero;
    final direction = Directionality.of(context) == TextDirection.rtl ? -_direction : _direction;
    return ClipRect(
      child: TweenAnimationBuilder<double>(
        key: ValueKey(widget.step),
        tween: Tween(begin: direction == 0 || instant ? 1 : 0, end: 1),
        duration: motion.duration,
        curve: motion.curve,
        child: widget.child,
        builder: (context, value, child) {
          final t = instant ? 1.0 : value;
          return IgnorePointer(
            ignoring: t < 1,
            child: FractionalTranslation(
              translation: Offset(direction * 0.25 * (1 - t), 0),
              child: Opacity(opacity: t, child: child),
            ),
          );
        },
      ),
    );
  }
}
