import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../l10n/l10n.dart';
import '../shell/adaptive/adaptive_layout.dart' show WindowClass;
import '../shell/page_frame.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import 'onboarding_button.dart';

/// Where a first-run page sits in the flow; [OnboardingScaffold] draws it as a
/// thin step bar in the top row. Provided by `OnboardingFlow`; absent when a
/// page is opened on its own (API key from settings).
class OnboardingProgress extends InheritedWidget {
  const OnboardingProgress({super.key, required this.step, required this.steps, this.since, required super.child});

  /// 1-based step shown as current.
  final int step;
  final int steps;

  /// When this step began. The current segment fills in only on a page built
  /// right then, not again when a step swaps its own inner pages.
  final DateTime? since;

  static OnboardingProgress? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OnboardingProgress>();

  @override
  bool updateShouldNotify(OnboardingProgress oldWidget) => step != oldWidget.step || steps != oldWidget.steps;
}

/// Shared first-run frame: a narrow reading column in portrait and a wider
/// column in landscape, both inside the system safe area.
///
/// Inside [OnboardingChrome] this renders only the page body; the chrome keeps
/// the backdrop and step bar alive across step changes. On its
/// own (settings, install, standalone pages) it draws the whole frame.
class OnboardingScaffold extends StatelessWidget {
  const OnboardingScaffold({super.key, required this.children, this.leading, this.actions, this.fillHeight = true});

  /// Laid out in a full-height column; use [Spacer]s to distribute space.
  final List<Widget> children;

  /// Kept below the scrolling content so the next tap lands in the same place.
  final Widget? actions;

  /// Reading pages don't need flex spacing or an extra intrinsic layout pass.
  final bool fillHeight;

  /// Optional widget pinned at the top-left (the back button).
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final body = _OnboardingBody(fillHeight: fillHeight, actions: actions, children: children);
    if (_OnboardingChromeScope.maybeOf(context) != null) return body;
    return _OnboardingFrame(leading: leading, showProgress: true, child: body);
  }
}

/// The lasting part of the first-run flow: backdrop and step bar.
/// Only the page body switches inside it, so the frame never fades or slides
/// away between steps.
class OnboardingChrome extends StatelessWidget {
  const OnboardingChrome({super.key, required this.child, this.showProgress = true, this.showBack = false});

  final Widget child;
  final bool showProgress;
  final bool showBack;

  @override
  Widget build(BuildContext context) => _OnboardingChromeScope(
    child: _OnboardingFrame(
      // Dispatch through PopScope so nested forms and permission screens
      // handle the toolbar arrow and Android Back in exactly the same order.
      leading: showBack
          ? DshIconButton(
              key: const ValueKey('onboarding-back'),
              icon: AppIcons.back,
              tooltip: context.l10n.commonBack,
              onPressed: () => Navigator.of(context).maybePop(),
            )
          : null,
      showProgress: showProgress,
      child: child,
    ),
  );
}

class _OnboardingChromeScope extends InheritedWidget {
  const _OnboardingChromeScope({required super.child});

  static _OnboardingChromeScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_OnboardingChromeScope>();

  @override
  bool updateShouldNotify(_OnboardingChromeScope oldWidget) => false;
}

class _OnboardingFrame extends StatelessWidget {
  const _OnboardingFrame({required this.child, this.leading, required this.showProgress});

  final Widget child;
  final Widget? leading;
  final bool showProgress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = OnboardingProgress.maybeOf(context);
    final size = MediaQuery.sizeOf(context);
    final landscape = size.width > size.height;
    final shortLandscape = landscape && size.height < WindowClass.compactHeight;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dshSystemOverlay(theme.brightness),
      child: AppBackdrop(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            // Width is capped *outside* IntrinsicHeight: intrinsic heights are
            // measured at the incoming width, and measuring wrapped text at the
            // full tablet width would under-estimate the column and overflow.
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: landscape ? 840 : 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Fixed above the scrolling content, like a page's top bar:
                    // the back key 12 in, the step bar centred on the screen.
                    SizedBox(
                      height: shortLandscape ? 48 : 56,
                      width: double.infinity,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (showProgress && progress != null)
                            OnboardingStepBar(
                              step: progress.step,
                              steps: progress.steps,
                              animate:
                                  progress.since != null &&
                                  DateTime.now().difference(progress.since!) < const Duration(milliseconds: 400),
                            ),
                          if (leading case final leading?) Positioned(left: 12, child: leading),
                        ],
                      ),
                    ),
                    Expanded(child: child),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingBody extends StatelessWidget {
  const _OnboardingBody({required this.children, required this.fillHeight, required this.actions});

  final Widget? actions;

  final List<Widget> children;
  final bool fillHeight;

  @override
  Widget build(BuildContext context) {
    final footer = actions;
    if (footer == null) return _scrollingBody(children);
    return LayoutBuilder(
      builder: (context, constraints) {
        // A keyboard or a very short window can leave too little space for
        // both a pinned footer and the form. Keep them in one scroll then.
        if (constraints.maxHeight < 240) {
          return _scrollingBody([...children, const SizedBox(height: 16), footer]);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _scrollingBody(children)),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.6),
              child: SingleChildScrollView(
                primary: false,
                padding: const EdgeInsets.fromLTRB(24, 8, 24, OnboardingActions.bottomInset),
                child: footer,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _scrollingBody(List<Widget> items) {
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: items),
    );
    if (!fillHeight) return SingleChildScrollView(child: content);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(child: content),
        ),
      ),
    );
  }
}

/// Thin segmented bar: one segment per step, done ones filled, the current one
/// filling in as the page arrives, the rest a quiet track.
class OnboardingStepBar extends StatelessWidget {
  const OnboardingStepBar({super.key, required this.step, required this.steps, this.animate = true});

  final int step;
  final int steps;

  /// Fill the current segment in (true) or show it already full.
  final bool animate;

  static const width = 120.0;
  static const height = 3.0;
  static const gap = 6.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final motion = AppPageMotion.of(context);
    final track = scheme.onSurface.withValues(alpha: scheme.brightness == Brightness.dark ? 0.14 : 0.10);
    Widget segment(double fill) => ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: track),
            FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: fill,
              child: ColoredBox(color: scheme.primary),
            ),
          ],
        ),
      ),
    );
    return Semantics(
      label: l10n.shellOnboardingStep(step, steps),
      child: SizedBox(
        width: width,
        child: Row(
          children: [
            for (var i = 1; i <= steps; i++) ...[
              if (i > 1) const SizedBox(width: gap),
              Expanded(
                child: i < step
                    ? segment(1)
                    : i > step
                    ? segment(0)
                    : TweenAnimationBuilder<double>(
                        key: ValueKey('onboarding-step-$step'),
                        tween: Tween(begin: animate ? 0 : 1, end: 1),
                        duration: motion.duration,
                        curve: motion.curve,
                        builder: (context, t, _) => segment(t),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Top of a first-run form step: a soft icon tile, the title, one short line.
class OnboardingHeader extends StatelessWidget {
  const OnboardingHeader({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.iconBackground,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Color? iconBackground;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: ShapeDecoration(
            color: iconBackground ?? scheme.primaryContainer,
            shape: roundedBorder(AppShape.md),
          ),
          child: SizedBox.square(
            dimension: 52,
            child: Icon(icon, size: 26, color: iconColor ?? scheme.onPrimaryContainer),
          ),
        ),
        const SizedBox(height: 22),
        Text(title, style: theme.textTheme.headlineMedium),
        if (message case final message?) ...[
          const SizedBox(height: 6),
          Text(message, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
        ],
      ],
    );
  }
}

/// One plain fact on a first-run step: a 20dp line icon and a short line.
class OnboardingFact extends StatelessWidget {
  const OnboardingFact({super.key, required this.icon, required this.text, this.color});

  final IconData icon;
  final String text;

  /// Icon and text in one colour (a warning); null: the usual pair.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color ?? theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 14),
          Expanded(
            child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}
