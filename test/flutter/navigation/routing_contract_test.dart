import 'package:dsh_app/links/page_links.dart';
import 'package:dsh_app/state/core/android_features.dart';
import 'package:dsh_app/ui/app_navigation.dart';
import 'package:dsh_app/ui/cordis/cordis_page.dart';
import 'package:dsh_app/ui/plugins/native/native_navigation.dart';
import 'package:dsh_app/ui/settings/settings_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('composed page resolver preserves session args, pages-only and platform gates', () {
    final android = ProviderContainer(
      overrides: [
        operatingSystemProvider.overrideWithValue('android'),
        appPageResolverProvider.overrideWithValue(pageForId),
      ],
    );
    addTearDown(android.dispose);
    final route = android.read(pageLinkResolverProvider);
    expect(route('settings', null), isA<SettingsScreen>());
    final cordis = route('cordis', 'session-42') as CordisPage;
    expect(cordis.sessionId, 'session-42');
    expect(route('reference', 'session-42'), isNull);
    expect(route('does-not-exist', null), isNull);

    final ios = ProviderContainer(
      overrides: [
        operatingSystemProvider.overrideWithValue('ios'),
        appPageResolverProvider.overrideWithValue(pageForId),
      ],
    );
    addTearDown(ios.dispose);
    expect(ios.read(pageLinkResolverProvider)('phone-files', null), isNull);
  });

  testWidgets('uncomposed native routes and app links do not navigate', (tester) async {
    var completed = false;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () async {
                await ref.read(nativeNavigationProvider).page(context, ref, 'settings');
                expect(ref.read(pageLinkResolverProvider)('settings', null), isNull);
                completed = true;
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(completed, isTrue);
    expect(find.text('Open'), findsOneWidget);
    expect(find.byType(SettingsScreen), findsNothing);
  });
}
