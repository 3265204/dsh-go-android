import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/state/account/account_state.dart';
import 'package:dsh_app/ui/account/account_widgets.dart' show AccountAvatar;
import 'package:dsh_app/ui/shell/sessions_drawer.dart' show IdentityBar;
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('drawer footer shows the DSH account avatar without host status text', (tester) async {
    var opened = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountProvider.overrideWithBuild(
            (ref, notifier) => const AccountState(
              phase: AccountPhase.signedIn,
              profile: AccountProfile(id: 'test', name: '小张'),
            ),
          ),
        ],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: Scaffold(
            body: IdentityBar(onAccount: () => opened = true, onFeatures: () {}, onSettings: () {}),
          ),
        ),
      ),
    );
    expect(find.byType(AccountAvatar), findsOneWidget);
    expect(find.text(appL10n.commonThisPhone), findsNothing);
    expect(find.text(appL10n.commonRunning), findsNothing);
    await tester.tap(find.byKey(const ValueKey('identity-account')));
    expect(opened, isTrue);
  });
}
