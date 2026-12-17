import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../links/page_links.dart';
import '../../state/engine/hosts_state.dart';
import '../common/app_sheet.dart';
import '../common/sheet_title_bar.dart';

import '../settings/settings_widgets.dart';
import '../shell/brand_mark.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';

/// Uses the web header's leading slot so native navigation never covers page controls.
/// [size] matches the control it replaces.
class WebMarkButton extends StatelessWidget {
  const WebMarkButton({super.key, required this.size, required this.tooltip, required this.label, required this.onTap});

  final double size;

  /// The long-press hint (and the semantics label's source), e.g. 原生功能
  /// or 返回.
  final String tooltip;

  /// What a screen reader calls the button (the mark says nothing by itself).
  final String label;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // The mark at the weight of the page's other glyphs (22 wide in a 44
    // key), centred on its ink rather than its box.
    final mark = size * 0.5 / BrandMark.aspect;
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: tooltip,
        child: SizedBox.square(
          dimension: size,
          child: DshSurface(
            tier: SurfaceTier.chrome,
            circle: true,
            onTap: onTap,
            child: Center(
              child: Transform.translate(
                offset: BrandMark.opticalShift(mark),
                child: BrandMark(size: mark, color: scheme.onSurface),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The handle: 网页模式's one key, opening its ways back to the native app.
class WebHandleButton extends StatelessWidget {
  const WebHandleButton({super.key, required this.size, required this.onNative});

  final double size;

  /// 切回原生界面 (the caller hands the conversation over first).
  final Future<void> Function() onNative;

  static String get tooltip => appL10n.webNativeFeatures;

  @override
  Widget build(BuildContext context) {
    final tooltip = context.l10n.webNativeFeatures;
    return WebMarkButton(
      size: size,
      tooltip: tooltip,
      label: tooltip,
      onTap: () => unawaited(showWebHandleSheet(context, onNative: onNative)),
    );
  }
}

/// 切回原生界面，App 设置，切换主机.
Future<void> showWebHandleSheet(BuildContext context, {required Future<void> Function() onNative}) =>
    showAppSheet<void>(context, builder: (_) => _HandleSheet(onNative: onNative));

class _HandleSheet extends ConsumerWidget {
  const _HandleSheet({required this.onNative});

  final Future<void> Function() onNative;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final host = ref.watch(activeHostProvider);
    final navigator = Navigator.of(context);

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetTitleBar('DSH'),
          SheetGroup(
            margin: const EdgeInsets.fromLTRB(SheetTitleBar.inset, 0, SheetTitleBar.inset, 12),
            children: [
              SettingsTile(
                key: const ValueKey('web-handle-native'),
                // 界面's mark, as in 设置 and the drawer.
                icon: AppIcons.swap,
                tinted: false,
                title: context.l10n.webSwitchToNative,
                chevron: false,
                onTap: () {
                  navigator.pop();
                  unawaited(onNative());
                },
              ),
              SettingsTile(
                key: const ValueKey('web-handle-settings'),
                icon: AppIcons.settings,
                tinted: false,
                title: context.l10n.webAppSettings,
                onTap: () {
                  final page = ref.read(appPageResolverProvider)('settings', null);
                  navigator.pop();
                  if (page != null) unawaited(navigator.push(MaterialPageRoute<void>(builder: (_) => page)));
                },
              ),
              SettingsTile(
                key: const ValueKey('web-handle-host'),
                icon: hostKindIcon(host.kind),
                tinted: false,
                title: context.l10n.webSwitchHost,
                onTap: () {
                  navigator.pop();
                  navigator.pop();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
