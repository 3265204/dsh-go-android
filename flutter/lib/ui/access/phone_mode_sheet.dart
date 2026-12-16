import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../state/phone/phone_state.dart';
import '../common/app_sheet.dart';
import '../common/expand_reveal.dart';
import '../common/list_page_row.dart';
import '../phone/phone_confirm_mode_text.dart';
import '../phone/phone_widgets.dart';
import '../theme/app_icons.dart';

/// No default: selecting a mode and confirming it are separate actions.
const phoneModeChoices = [PhoneConfirmMode.ask, PhoneConfirmMode.always];

/// The chosen mode; null when the sheet was closed without one.
Future<PhoneConfirmMode?> showPhoneModeSheet(BuildContext context) => showAppSheet<PhoneConfirmMode>(
  context,
  isScrollControlled: true,
  waitUntilClosed: true,
  builder: (_) => const PhoneModeSheet(),
);

class PhoneModeSheet extends StatefulWidget {
  const PhoneModeSheet({super.key});

  @override
  State<PhoneModeSheet> createState() => _PhoneModeSheetState();
}

class _PhoneModeSheetState extends State<PhoneModeSheet> {
  PhoneConfirmMode? _picked;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final picked = _picked;
    final auto = picked == PhoneConfirmMode.always;
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(l10n.phoneModeTitle, maxLines: null),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(kSheetGutter, 0, kSheetGutter, 12),
                    child: Text(
                      l10n.phoneModeMessage,
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ),
                  SheetGroup(
                    key: const ValueKey('phone-mode-choices'),
                    children: [
                      for (final mode in phoneModeChoices)
                        _ModeRow(mode: mode, selected: mode == picked, onTap: () => setState(() => _picked = mode)),
                    ],
                  ),
                  ExpandReveal(
                    open: auto,
                    child: PhoneNote(
                      key: const ValueKey('phone-mode-auto-note'),
                      icon: AppIcons.lock,
                      title: l10n.phoneModeAutoNoteTitle,
                      text: l10n.phoneModeAutoNote,
                      margin: const EdgeInsets.fromLTRB(kSheetGutter, 12, kSheetGutter, 0),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(kSheetGutter, 20, kSheetGutter, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const ValueKey('phone-mode-back'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: () => Navigator.pop(context),
                    child: Text(l10n.commonBack, textAlign: TextAlign.center),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey('phone-mode-confirm'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      padding: const EdgeInsets.all(10),
                    ),
                    onPressed: picked == null ? null : () => Navigator.pop(context, picked),
                    child: Text(auto ? l10n.riskConfirmAlwaysAction : l10n.commonContinue, textAlign: TextAlign.center),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeRow extends StatelessWidget {
  const _ModeRow({required this.mode, required this.selected, required this.onTap});

  final PhoneConfirmMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        child: ListPageRow(
          key: ValueKey('phone-mode-${mode.name}'),
          icon: mode.icon,
          title: mode.label,
          subtitle: mode.detail,
          titleMaxLines: 3,
          subtitleMaxLines: 8,
          chevron: false,
          onTap: onTap,
          trailing: Icon(
            selected ? AppIcons.radioOn : AppIcons.radioOff,
            key: ValueKey('phone-mode-${mode.name}-mark'),
            size: 22,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
