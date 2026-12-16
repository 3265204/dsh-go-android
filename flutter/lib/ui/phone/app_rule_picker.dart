import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../state/phone/phone_state.dart';
import '../common/app_sheet.dart';
import '../common/list_page_row.dart';
import '../theme/app_icons.dart';

/// Load launchable apps only on request and keep the search local. Packages
/// without a visible launcher activity are still editable by exact name.
class AppRulePicker extends ConsumerStatefulWidget {
  const AppRulePicker({super.key});

  @override
  ConsumerState<AppRulePicker> createState() => _AppRulePickerState();
}

class _AppRulePickerState extends ConsumerState<AppRulePicker> {
  static final _package = RegExp(r'^[A-Za-z][A-Za-z0-9_]*(\.[A-Za-z0-9_]+)+$');
  late final _apps = ref.read(phoneChannelProvider).appRuleCandidates();
  String _text = '';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      top: false,
      minimum: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(l10n.phoneAppRulesAdd),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: kSheetGutter, vertical: 8),
            child: TextField(
              key: const ValueKey('app-rules-search'),
              autocorrect: false,
              decoration: InputDecoration(hintText: l10n.phoneAppRulesPackage, prefixIcon: const Icon(AppIcons.search)),
              onChanged: (value) => setState(() => _text = value.trim()),
            ),
          ),
          Flexible(
            child: FutureBuilder<Map<String, String>>(
              future: _apps,
              builder: (context, snapshot) {
                final apps = snapshot.data ?? const <String, String>{};
                final query = _text.toLowerCase();
                final rows = apps.entries
                    .where(
                      (e) =>
                          _package.hasMatch(e.key) &&
                          (e.key.toLowerCase().contains(query) || e.value.toLowerCase().contains(query)),
                    )
                    .toList();
                if (_package.hasMatch(_text) && !apps.containsKey(_text)) {
                  rows.add(MapEntry(_text, knownAppLabels[_text] ?? _text));
                }
                if (rows.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(kSheetGutter),
                    child: Text(
                      snapshot.connectionState == ConnectionState.done
                          ? l10n.phoneAppRulesPackageHint
                          : l10n.phoneControlLoading,
                    ),
                  );
                }
                return ListView.builder(
                  shrinkWrap: true,
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  itemCount: rows.length,
                  itemBuilder: (context, index) {
                    final entry = rows[index];
                    return ListPageRow(
                      key: ValueKey('pick-${entry.key}'),
                      title: entry.value,
                      subtitle: entry.key != entry.value ? entry.key : null,
                      subtitleMaxLines: 2,
                      onTap: () => Navigator.pop(context, entry),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
