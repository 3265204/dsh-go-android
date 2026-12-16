part of './chat_screen.dart';

/// Compact floating glass capsule expanded directly above the composer when
/// long-pressing send during a running turn (gated by `AppMotion.dynamicToolbar`).
class _SendModeToolbar extends StatelessWidget {
  const _SendModeToolbar({required this.onPick});

  final ValueChanged<SendMode> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dsh = DshColors.of(context);
    final items = [
      (SendMode.steer, AppIcons.steer, l10n.chatSteer, l10n.chatSteerHint, colors.primary, true),
      (SendMode.interrupt, AppIcons.interrupt, l10n.chatInterruptAndSend, l10n.chatInterruptHint, dsh.warning, false),
      (SendMode.queue, AppIcons.queued, l10n.chatQueue, l10n.chatQueueHint, colors.onSurfaceVariant, false),
    ];
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Semantics(
        container: true,
        label: l10n.chatSendMode,
        child: DshSurface(
          key: const ValueKey('send-mode-toolbar'),
          tier: SurfaceTier.chrome,
          stadium: true,
          padding: const EdgeInsets.all(5),
          child: Material(
            type: MaterialType.transparency,
            child: HorizontalEdgeFade(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    for (final (mode, icon, label, hint, iconColor, highlight) in items)
                      Tooltip(
                        message: hint,
                        child: Semantics(
                          button: true,
                          label: label,
                          hint: hint,
                          excludeSemantics: true,
                          onTap: () => onPick(mode),
                          child: Pressable(
                            child: InkWell(
                              key: ValueKey('send-mode-${mode.name}'),
                              customBorder: const StadiumBorder(),
                              onTap: () => onPick(mode),
                              child: Container(
                                constraints: const BoxConstraints(minHeight: 36),
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                decoration: highlight
                                    ? ShapeDecoration(
                                        color: colors.primary.withValues(alpha: 0.1),
                                        shape: const StadiumBorder(),
                                      )
                                    : null,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: 6,
                                  children: [
                                    Icon(icon, size: 16, color: iconColor),
                                    Text(
                                      label,
                                      maxLines: 1,
                                      softWrap: false,
                                      style: theme.textTheme.labelMedium?.copyWith(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: colors.onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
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
