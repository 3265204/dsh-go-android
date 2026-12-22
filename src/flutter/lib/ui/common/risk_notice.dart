import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../feel/feel.dart';
import '../../l10n/l10n.dart';
import '../../state/plugins/ask_ai.dart';
import '../../state/misc/risk_notice_store.dart';
import '../theme/theme.dart';
import './app_sheet.dart';
import './ask_ai.dart';
import './hold_to_confirm.dart';

/// Dismissing a prompt never grants consent, regardless of its risk level.
enum RiskLevel {
  /// Always ask, without an opt-out.
  high,

  /// Ask until the user confirms with the opt-out checked.
  medium,
}

/// One notice: what it asks, what the main key says, and where 「问 AI」 goes.
@immutable
class RiskNotice {
  const RiskNotice({
    required this.id,
    required this.level,
    required this.title,
    required this.body,
    required this.action,
    this.ask,
    this.holdHint,
  }) : assert(holdHint == null || level == RiskLevel.high);

  /// Stable: 「不再提示」 is stored under it.
  final String id;
  final RiskLevel level;

  /// The question, read whole (it wraps rather than being cut).
  final String title;

  /// The consequence, in a sentence.
  final String body;

  /// The main key: the action itself (「允许读写」), never 「确定」.
  final String action;

  /// The question 「不确定？问 AI」 asks; none where the guide is silent.
  final AskAiTopic? ask;

  /// When present, only a sustained hold can approve this high-risk notice.
  final String? holdHint;
}

/// Every notice in one place, so the ids stay stable and the copy is read
/// together.
abstract final class RiskNotices {
  /// 手机操控 › 确认方式 › 跳过常规确认.
  static RiskNotice get phoneConfirmAlways => RiskNotice(
    id: 'phone.confirm-always',
    level: RiskLevel.high,
    title: appL10n.phoneConfirmAlwaysTitle,
    body: appL10n.phoneConfirmAlwaysBody,
    action: appL10n.riskConfirmAlwaysAction,
    ask: AskAiTopic.phoneAlways,
  );

  static RiskNotice get phoneConfirmByApp => RiskNotice(
    id: 'phone.confirm-by-app',
    level: RiskLevel.high,
    title: appL10n.phoneConfirmByAppTitle,
    body: appL10n.phoneConfirmByAppBody,
    action: appL10n.phoneConfirmSilentAction,
    holdHint: appL10n.phoneUnlockHoldHint,
  );

  /// 手机操控 › 确认方式 › 无限制模式.
  static RiskNotice get phoneConfirmSilent => RiskNotice(
    id: 'phone.confirm-silent',
    level: RiskLevel.high,
    title: appL10n.phoneConfirmSilentTitle,
    body: appL10n.phoneConfirmSilentBody,
    action: appL10n.phoneConfirmSilentAction,
    holdHint: appL10n.phoneUnlockHoldHint,
  );

  /// 应用名单: 不碰 → 照常 ([fromDeny]) or 每一步都确认 → 照常.
  static RiskNotice appRule(String app, {required bool fromDeny}) => RiskNotice(
    id: fromDeny ? 'phone.app-rule.allow' : 'phone.app-rule.skip-steps',
    level: RiskLevel.high,
    title: fromDeny ? appL10n.phoneAppRulesLoosenTitle(app) : appL10n.phoneAppRulesSkipStepsTitle(app),
    body: fromDeny ? appL10n.phoneAppRulesLoosenBody : appL10n.phoneAppRulesSkipStepsBody,
    action: appL10n.phoneAppRulesAcceptRisk,
    ask: AskAiTopic.appRules,
  );

  /// 设置 › 自动执行命令, and the 完全权限 preset.
  static RiskNotice get fullAccess => RiskNotice(
    id: 'permission.full-access',
    level: RiskLevel.high,
    title: appL10n.hubSettingsFullAccessTitle,
    body: appL10n.hubSettingsFullAccessBody,
    action: appL10n.riskFullAccessAction,
    ask: AskAiTopic.fullAccess,
  );

  /// The 自动审查 preset: the model still checks each action.
  static RiskNotice get autoReview => RiskNotice(
    id: 'permission.auto-review',
    level: RiskLevel.medium,
    title: appL10n.featuresPermissionAutoTitle,
    body: appL10n.featuresPermissionAutoWarning,
    action: appL10n.riskAutoReviewAction,
  );

  /// 设置 › 访问手机文件.
  static RiskNotice get phoneFiles => RiskNotice(
    id: 'settings.phone-files',
    level: RiskLevel.high,
    title: appL10n.hubSettingsStorageTitle,
    body: appL10n.hubSettingsStorageBody,
    action: appL10n.hubSettingsStorageAllow,
    ask: AskAiTopic.phoneFiles,
  );

  /// The same, picked on first run: no engine runs yet, nothing restarts.
  static RiskNotice get phoneFilesFirstRun => RiskNotice(
    id: 'settings.phone-files',
    level: RiskLevel.high,
    title: appL10n.hubSettingsStorageTitle,
    body: appL10n.accessFilesRiskBody,
    action: appL10n.hubSettingsStorageAllow,
    ask: AskAiTopic.phoneFiles,
  );

  /// The approval card's 本对话都允许: this conversation only, until restart.
  static RiskNotice get allowForChat => RiskNotice(
    id: 'chat.allow-for-chat',
    level: RiskLevel.medium,
    title: appL10n.riskAllowForChatTitle,
    body: appL10n.riskAllowForChatBody,
    action: appL10n.riskAllowForChatAction,
    ask: AskAiTopic.allowForChat,
  );

  /// 不打扰模式 › Root and 自动恢复无障碍's 申请 root 授权: the root manager's
  /// own prompt comes next.
  static RiskNotice get rootChannel => RiskNotice(
    id: 'phone.root',
    level: RiskLevel.medium,
    title: appL10n.phonePrivilegedRootRiskTitle,
    body: appL10n.phonePrivilegedRootRiskBody,
    action: appL10n.phonePrivilegedRootPrepare,
  );
}

/// What the sheet was left with (null: × or back).
enum RiskChoice {
  /// The main key.
  proceed,

  /// The main key with 「不再提示」 ticked.
  proceedSilenced,

  /// 「不确定？问 AI」.
  ask,
}

/// Shows [notice] (a medium one only until it was confirmed with 「不再提示」)
/// and resolves true to go ahead. 「问 AI」 resolves false and opens the
/// question in a new conversation.
Future<bool> confirmRisk(
  BuildContext context,
  RiskNotice notice, {
  bool onboarding = false,
  ValueChanged<ModalRoute<Object?>>? onRouteChanged,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final store = container.read(riskNoticeStoreProvider);
  if (notice.level == RiskLevel.medium && await store.silenced(notice.id)) return true;
  if (!context.mounted) return false;
  final ask = !onboarding && container.read(askAiAvailableProvider) ? notice.ask : null;
  final choice = await showAppSheet<RiskChoice>(
    context,
    dismissal: SheetDismissal.button,
    isScrollControlled: true,
    waitUntilClosed: onboarding,
    onRouteChanged: onRouteChanged == null ? null : (route, _) => onRouteChanged(route),
    builder: (_) => RiskNoticeSheet(notice: notice, canAsk: ask != null),
  );
  switch (choice) {
    case RiskChoice.proceed:
      return true;
    case RiskChoice.proceedSilenced:
      await store.silence(notice.id);
      return true;
    case RiskChoice.ask:
      if (context.mounted) unawaited(askAi(context, ask!));
      return false;
    case null:
      return false;
  }
}

/// The notice's sheet; pops a [RiskChoice].
class RiskNoticeSheet extends StatefulWidget {
  const RiskNoticeSheet({super.key, required this.notice, this.canAsk = false});

  final RiskNotice notice;

  /// Shows 「不确定？问 AI」 (the notice has a question and 问 AI is available).
  final bool canAsk;

  /// The main key's height at 1× text (it grows with larger text).
  static const buttonHeight = 48.0;

  @override
  State<RiskNoticeSheet> createState() => _RiskNoticeSheetState();
}

class _RiskNoticeSheetState extends State<RiskNoticeSheet> {
  var _silence = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = DshColors.of(context);
    final notice = widget.notice;
    final high = notice.level == RiskLevel.high;
    final holdHint = notice.holdHint;
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(notice.title, maxLines: null),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: kSheetGutter),
                    child: Text(
                      notice.body,
                      style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ),
                  if (!high)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: SilenceToggle(value: _silence, onChanged: (v) => setState(() => _silence = v)),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(kSheetGutter, 20, kSheetGutter, 0),
            child: holdHint != null
                ? HoldToConfirmButton(
                    label: notice.action,
                    hint: holdHint,
                    onConfirmed: () {
                      if (ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context, RiskChoice.proceed);
                    },
                  )
                : FilledButton(
                    key: const ValueKey('risk-confirm'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(RiskNoticeSheet.buttonHeight),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                      backgroundColor: high ? colors.danger : null,
                      foregroundColor: high ? colors.onDanger : null,
                    ),
                    onPressed: () =>
                        Navigator.pop(context, !high && _silence ? RiskChoice.proceedSilenced : RiskChoice.proceed),
                    child: Text(notice.action, textAlign: TextAlign.center),
                  ),
          ),
          if (widget.canAsk)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Center(child: AskAiLink(onPressed: () => Navigator.pop(context, RiskChoice.ask))),
            ),
          SizedBox(height: widget.canAsk ? 6 : 16),
        ],
      ),
    );
  }
}

/// 「☑ 不再提示」: the box's visible square on the sheet's 20 gutter, the
/// whole line one tap target.
class SilenceToggle extends StatelessWidget {
  const SilenceToggle({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  /// The compact, shrink-wrapped checkbox is 32 square around its 18 box.
  static const boxInset = (32 - 18) / 2;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: kSheetGutter - boxInset, end: kSheetGutter),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: MergeSemantics(
          child: InkWell(
            key: const ValueKey('risk-silence'),
            borderRadius: AppShape.radiusSm,
            onTap: () {
              Feel.toggle(!value);
              onChanged(!value);
            },
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    value: value,
                    onChanged: feelCheck((v) => onChanged(v ?? false)),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      context.l10n.riskDontShowAgain,
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
