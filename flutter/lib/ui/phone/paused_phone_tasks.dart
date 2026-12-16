import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../phone/phone_channel.dart';
import '../common/list_page_row.dart';
import '../theme/app_icons.dart';
import './phone_widgets.dart';

/// The live notification only represents one owner. Every paused task needs
/// an independent control even without overlays or notification permission.
class PausedPhoneTasks extends StatelessWidget {
  const PausedPhoneTasks({super.key, required this.status, required this.onContinue, required this.onStop});

  final PhoneStatus status;
  final ValueChanged<int>? onContinue;
  final ValueChanged<int>? onStop;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final paused = <int, PhoneTaskStatus>{
      for (final task in status.taskProtocol == 1 ? status.tasks : [status.task])
        if (task.id != null &&
            task.id! > 0 &&
            task.active &&
            task.paused &&
            !task.stopped &&
            !task.retiring &&
            !task.finishing &&
            !task.draining &&
            !task.settling &&
            !task.cleanupFailed)
          task.id!: task,
    };
    if (paused.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        for (final MapEntry(key: id, value: task) in paused.entries)
          ListPageCard(
            key: ValueKey('phone-paused-$id'),
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            children: [
              ListPageRow(
                icon: AppIcons.paused,
                iconColor: Theme.of(context).colorScheme.primary,
                title: l10n.phonePausedTask(id),
                titleMaxLines: 2,
                subtitle: task.app,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    TextButton(
                      key: ValueKey('phone-paused-stop-$id'),
                      onPressed: onStop == null ? null : () => onStop!(id),
                      child: Text(l10n.commonStop),
                    ),
                    FixButton(
                      key: ValueKey('phone-continue-$id'),
                      label: l10n.commonContinue,
                      onPressed: onContinue == null ? null : () => onContinue!(id),
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }
}
