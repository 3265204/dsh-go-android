import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../state/engine/runtime_capabilities_state.dart';
import '../../state/session/quick_panel_state.dart';
import '../shell/drawer/drawer_destination.dart';
import '../shell/quick_panel.dart';
import '../terminal/terminal_page.dart';
import '../theme/app_icons.dart';
import './conversation_overview.dart' show openConversationTab;
import './conversation_panes.dart';

// The side panel with a conversation open: 信息, the terminal and the full page
// beside it, the shortcuts at its foot. Plugin panels were removed with plugins.

class ConversationPanel extends ConsumerWidget {
  const ConversationPanel({super.key, required this.sessionId, required this.onOpen});

  final String sessionId;
  final ValueChanged<DrawerDestination> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final destinations = ref.watch(quickPanelProvider.select((p) => p.items));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.shellPanelOverview,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 4),
              if (ref.watch(showTerminalProvider))
                _Key(
                  key: const ValueKey('pane-terminal'),
                  icon: AppIcons.terminal,
                  label: l10n.hubTerminal,
                  onTap: () => Navigator.of(context).push(TerminalPage.route(sessionId)),
                ),
              _Key(
                key: const ValueKey('pane-open-full'),
                icon: AppIcons.openExternal,
                label: l10n.shellPanelOpenFull,
                onTap: () => openConversationTab(context, sessionId, null),
              ),
            ],
          ),
        ),
        Expanded(
          // Not the chat's scroll controller, which a tap on the status bar goes to.
          child: PrimaryScrollController.none(
            child: KeyedSubtree(key: ValueKey(sessionId), child: ConversationPane.overview.build(sessionId)),
          ),
        ),
        if (destinations.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
            // Every shortcut ticked on a narrow phone doesn't fit on one line.
            child: Wrap(
              alignment: WrapAlignment.spaceEvenly,
              children: [
                for (final destination in destinations)
                  _Key(
                    key: ValueKey('quick-panel-${destination.name}'),
                    icon: destination.icon,
                    label: destination.label(l10n),
                    onTap: () => onOpen(destination),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Tooltip(
        message: label,
        child: InkResponse(
          onTap: onTap,
          radius: 22,
          child: SizedBox.square(dimension: 40, child: Icon(icon, size: 20, color: colors.onSurfaceVariant)),
        ),
      ),
    );
  }
}
