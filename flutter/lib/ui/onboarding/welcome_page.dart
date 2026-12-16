import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../state/account/app_info.dart';
import '../common/fade_in.dart';
import '../launch/launch_overlay.dart';
import '../shell/brand_mark.dart';
import '../theme/theme.dart';
import './onboarding_scaffold.dart';
import './usage_notice_row.dart';

/// First screen on a fresh install: mostly empty space, the brand mark easing
/// in, one sentence and one button. Over the button, the one thing everyone
/// is told on first run: anonymous usage statistics, with their switch. The
/// slogan sits quietly at the bottom.
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key, required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = DshColors.of(context);
    // The launch screen sits over this page while its motion plays. Hold the
    // entrance until that layer starts fading, so the first screen of onboarding
    // arrives with the splash instead of finishing unseen behind it.
    final revealed = !LaunchUnder.covers(context);
    return OnboardingScaffold(
      children: [
        const Spacer(flex: 5),
        Center(child: _BrandArrival(enabled: revealed)),
        const SizedBox(height: 36),
        FadeSlideIn(
          enabled: revealed,
          delay: const Duration(milliseconds: 80),
          // Letter spacing also trails the last letter: pad the leading side
          // by the same amount so the word sits on the centre line.
          child: Padding(
            padding: const EdgeInsets.only(left: 3),
            child: Text(
              AppInfo.wordmark,
              textAlign: TextAlign.center,
              style: AppType.wordmark(size: 15, color: colors.textTertiary).copyWith(letterSpacing: 3),
            ),
          ),
        ),
        const SizedBox(height: 10),
        FadeSlideIn(
          enabled: revealed,
          delay: const Duration(milliseconds: 120),
          // A plain Material surface keeps the welcome message lightweight.
          child: Text(
            l10n.shellWelcomeMessage,
            textAlign: TextAlign.center,
            style: theme.textTheme.displaySmall?.copyWith(height: 1.35),
          ),
        ),
        const Spacer(flex: 6),
        FadeSlideIn(enabled: revealed, delay: const Duration(milliseconds: 180), child: const UsageNoticeRow()),
        const SizedBox(height: 20),
        FadeSlideIn(
          enabled: revealed,
          delay: const Duration(milliseconds: 230),
          child: FilledButton(onPressed: onStart, child: Text(l10n.shellGetStarted)),
        ),
        const SizedBox(height: 16),
        Text(
          AppInfo.slogan,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(color: colors.textTertiary),
        ),
      ],
    );
  }
}

/// The brand mark in a Material You tonal circle, easing in (fade + a slight
/// grow) the first time the page shows. Still under reduced motion.
class _BrandArrival extends StatefulWidget {
  const _BrandArrival({required this.enabled});

  final bool enabled;

  @override
  State<_BrandArrival> createState() => _BrandArrivalState();
}

class _BrandArrivalState extends State<_BrandArrival> with SingleTickerProviderStateMixin {
  late final AnimationController _arrive = AnimationController(vsync: this, duration: AppMotion.slow);
  late final Animation<double> _curve = CurvedAnimation(parent: _arrive, curve: AppMotion.enter);

  static const _badge = 96.0;
  static const _mark = 48.0;

  @override
  void didUpdateWidget(_BrandArrival oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled && !oldWidget.enabled) _start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _arrive.value = 1;
    } else if (widget.enabled && _arrive.isDismissed) {
      _arrive.forward();
    }
  }

  void _start() {
    if (AppMotion.reduced(context)) {
      _arrive.value = 1;
    } else if (_arrive.isDismissed) {
      _arrive.forward();
    }
  }

  @override
  void dispose() {
    _arrive.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: _badge,
      child: AnimatedBuilder(
        animation: _curve,
        builder: (context, child) => Opacity(
          opacity: widget.enabled || AppMotion.reduced(context) ? _curve.value : 0,
          child: Transform.scale(scale: 0.94 + 0.06 * _curve.value, child: child),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(shape: BoxShape.circle, color: scheme.primaryContainer),
          child: const Center(child: BrandMark(size: _mark)),
        ),
      ),
    );
  }
}
