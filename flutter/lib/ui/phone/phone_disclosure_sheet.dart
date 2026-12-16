import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../state/plugins/ask_ai.dart' show askAiAvailableProvider;
import '../common/app_sheet.dart';
import '../common/ask_ai.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';

/// How the disclosure was left (null: dragged away).
enum PhoneDisclosureAnswer { agree, notNow, ask }

/// Only explicit agreement authorizes the next step. Setup has no active chat
/// and must finish dismissing this sheet before it asks for a confirmation mode.
Future<bool> showPhoneDisclosure(BuildContext context, {bool harmony = false, bool onboarding = false}) async {
  final answer = await showAppSheet<PhoneDisclosureAnswer>(
    context,
    isScrollControlled: true,
    waitUntilClosed: onboarding,
    builder: (_) => PhoneDisclosureSheet(harmony: harmony, onboarding: onboarding),
  );
  if (answer == PhoneDisclosureAnswer.ask && context.mounted) {
    unawaited(askAi(context, AskAiTopic.phoneControl));
  }
  return answer == PhoneDisclosureAnswer.agree;
}

class PhoneDisclosureSheet extends ConsumerWidget {
  const PhoneDisclosureSheet({super.key, this.harmony = false, this.onboarding = false});

  final bool harmony;
  final bool onboarding;

  List<Widget> _items(L10n l10n) => harmony
      ? [
          _Item(AppIcons.operate, l10n.systemActionsDisclosureWhatTitle, l10n.systemActionsDisclosureWhatBody),
          _Item(AppIcons.time, l10n.systemActionsDisclosureWhenTitle, l10n.systemActionsDisclosureWhenBody),
          _Item(AppIcons.cloud, l10n.systemActionsDisclosureWhoTitle, l10n.systemActionsDisclosureWhoBody),
          _Item(AppIcons.blocked, l10n.systemActionsDisclosureNeverTitle, l10n.systemActionsDisclosureNeverBody),
          _Item(AppIcons.lock, l10n.systemActionsDisclosureStopTitle, l10n.systemActionsDisclosureStopBody),
        ]
      : [
          _Item(AppIcons.readText, l10n.phoneDisclosureWhatTitle, l10n.phoneDisclosureWhatBody),
          _Item(AppIcons.cloud, l10n.phoneDisclosureWhoTitle, l10n.phoneDisclosureWhoBody),
          _Item(AppIcons.blocked, l10n.phoneDisclosureNeverTitle, l10n.phoneDisclosureNeverBody),
          _Item(AppIcons.operate, l10n.phoneDisclosureStopTitle, l10n.phoneDisclosureStopBody),
        ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = DshColors.of(context);
    // The question it would ask is about reading the screen.
    final canAsk = !onboarding && !harmony && ref.watch(askAiAvailableProvider);
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(harmony ? l10n.systemActionsDisclosureTitle : l10n.phoneDisclosureTitle, maxLines: null),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(kSheetGutter, 0, kSheetGutter, 12),
                    child: Text(
                      harmony ? l10n.systemActionsDisclosureIntro : l10n.phoneDisclosureIntro,
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ),
                  SheetGroup(children: _items(l10n)),
                  if (!onboarding && !harmony)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(kSheetGutter, 10, kSheetGutter, 0),
                      child: Text(
                        l10n.phoneDisclosureRestartNote,
                        style: theme.textTheme.bodySmall?.copyWith(color: colors.textTertiary),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(kSheetGutter, 16, kSheetGutter, canAsk ? 0 : 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: () => Navigator.pop(context, PhoneDisclosureAnswer.notNow),
                    child: Text(onboarding ? l10n.commonBack : l10n.phoneDisclosureNotNow, textAlign: TextAlign.center),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      padding: const EdgeInsets.all(10),
                    ),
                    onPressed: () => Navigator.pop(context, PhoneDisclosureAnswer.agree),
                    child: Text(
                      onboarding ? l10n.phoneDisclosureAgreeContinue : l10n.phoneDisclosureAgreeEnable,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (canAsk)
            Padding(
              padding: const EdgeInsets.fromLTRB(kSheetGutter, 6, kSheetGutter, 6),
              child: Center(child: AskAiLink(onPressed: () => Navigator.pop(context, PhoneDisclosureAnswer.ask))),
            ),
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item(this.icon, this.title, this.text);

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 24, height: 22, child: Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall?.copyWith(fontSize: 15, height: 1.45)),
                  const SizedBox(height: 2),
                  Text(
                    text,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
