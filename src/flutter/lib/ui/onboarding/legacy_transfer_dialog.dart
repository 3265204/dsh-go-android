import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'onboarding_button.dart';

/// Keeps the main action on the onboarding button line while the body changes.
/// The dialog route supplies the safe area and Material handles keyboard insets.
class LegacyTransferDialog extends StatelessWidget {
  const LegacyTransferDialog({
    super.key,
    required this.title,
    required this.children,
    required this.action,
    this.dismiss,
    this.busy = false,
  });

  final String title;
  final List<Widget> children;
  final Widget? action;
  final Widget? dismiss;
  final bool busy;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final height = bounds.maxHeight - MediaQuery.viewInsetsOf(context).vertical;
      final compact = height < 340;
      final alternate = compact ? null : dismiss;
      // Keep the route inset constant so the button doesn't animate down
      // when the dismiss action disappears on completion.
      const margin = 12.0;
      final below = compact
          ? margin
          : alternate == null
          ? OnboardingActions.bottomInset
          : OnboardingActions.bottomInset - margin;
      final lift = !compact && alternate == null ? OnboardingActions.primaryInset - margin - below : 0.0;
      final edge = bounds.maxWidth < 360 || compact ? 16.0 : 24.0;
      final primary = action ?? const SizedBox(height: 48, child: Center(child: LinearProgressIndicator()));
      final footer = alternate == null ? primary : OnboardingActions(primary: primary, secondary: alternate);
      return Padding(
        padding: EdgeInsets.only(bottom: lift),
        child: AlertDialog(
          alignment: Alignment.bottomCenter,
          constraints: const BoxConstraints.tightFor(width: 440),
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: margin),
          clipBehavior: Clip.antiAlias,
          scrollable: true,
          titlePadding: EdgeInsets.fromLTRB(edge, compact ? 16 : 24, edge, 0),
          title: Text(title),
          contentPadding: EdgeInsets.fromLTRB(edge, 12, edge, 8),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...children,
              if (busy && action != null) ...[const SizedBox(height: 16), const LinearProgressIndicator()],
              if (compact && dismiss != null) dismiss!,
            ],
          ),
          actionsPadding: EdgeInsets.fromLTRB(edge, 8, edge, below),
          actions: [
            SizedBox(
              width: double.infinity,
              // An unusually tall wrapped label must leave room to read the message.
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: math.max(0, (height - lift - 32 - below) * .55)),
                child: SingleChildScrollView(
                  primary: false,
                  child: SizedBox(width: double.infinity, child: footer),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
