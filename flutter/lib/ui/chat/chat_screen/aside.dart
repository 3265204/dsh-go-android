part of '../chat_screen.dart';

/// The dock (todo / goal bars, the run strip) folding toward the composer
/// while a phone on its side types ([aside]).
///
/// Nothing but pass-through boxes at rest (no clip, no layer): the bars'
/// shadows and shared glass stay as they are, and the bars stay mounted, so
/// an open checklist is still open when the keyboard goes.
class _DockAside extends StatefulWidget {
  const _DockAside({required this.aside, required this.child});

  final bool aside;
  final Widget child;

  @override
  State<_DockAside> createState() => _DockAsideState();
}

class _DockAsideState extends State<_DockAside> with SingleTickerProviderStateMixin {
  late final AnimationController _shown = AnimationController(vsync: this, value: widget.aside ? 0 : 1);
  late final Animation<double> _height = CurvedAnimation(parent: _shown, curve: AppMotion.std);

  @override
  void didUpdateWidget(_DockAside oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.aside == oldWidget.aside) return;
    _shown.duration = AppMotion.of(context, AppMotion.standard);
    if (widget.aside) {
      _shown.reverse();
    } else {
      _shown.forward();
    }
  }

  @override
  void dispose() {
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _height,
    child: widget.child,
    builder: (context, child) {
      final t = _height.value;
      return IgnorePointer(
        ignoring: widget.aside,
        child: ExcludeSemantics(
          excluding: t == 0,
          child: TickerMode(
            enabled: t > 0,
            child: Align(
              alignment: Alignment.bottomCenter,
              heightFactor: t,
              // Gone before the space closes, so nothing shows over the
              // chat while it folds.
              child: Opacity(opacity: ((t - 0.4) / 0.6).clamp(0.0, 1.0), child: child),
            ),
          ),
        ),
      );
    },
  );
}

/// The header, stepping aside ([aside]) for the keyboard on a phone on its
/// side: it fades and lifts away, and a plain fade under the status bar
/// takes its place so the chat scrolling up there still reads cleanly.
class _HeaderAside extends StatelessWidget {
  const _HeaderAside({required this.aside, required this.child});

  final bool aside;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.of(context, AppMotion.standard);
    return Stack(
      // The header's own fade runs past its bar.
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: aside ? 1 : 0,
              duration: duration,
              curve: AppMotion.std,
              child: TopFade(height: MediaQuery.paddingOf(context).top + 12),
            ),
          ),
        ),
        IgnorePointer(
          ignoring: aside,
          child: ExcludeSemantics(
            excluding: aside,
            child: AnimatedSlide(
              offset: aside ? const Offset(0, -0.2) : Offset.zero,
              duration: duration,
              curve: AppMotion.std,
              child: AnimatedOpacity(opacity: aside ? 0 : 1, duration: duration, curve: AppMotion.std, child: child),
            ),
          ),
        ),
      ],
    );
  }
}
