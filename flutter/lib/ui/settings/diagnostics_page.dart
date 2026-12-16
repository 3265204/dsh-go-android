import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../engine/diagnostics_export_card.dart';
import '../shell/page_frame.dart';

// SPDX-FileCopyrightText: 2026 CikeSeven
// SPDX-License-Identifier: MIT
// See THIRD_PARTY_NOTICES.md.

class DiagnosticsPage extends StatelessWidget {
  const DiagnosticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppPage.list(
      title: l10n.pluginsDiagnostics,
      subtitle: Text(l10n.phoneDiagnosticsNote),
      children: const [DiagnosticsExportCard(flat: true)],
    );
  }
}
