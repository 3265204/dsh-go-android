import 'dart:convert';
import 'dart:io';

import 'package:dsh_app/links/page_links.dart';
import 'package:dsh_app/ui/app_navigation.dart';
import 'package:dsh_app/ui/cordis/cordis_page.dart';
import 'package:dsh_app/ui/plugins/native/native_navigation.dart';
import 'package:dsh_app/ui/settings/index/spots.dart';
import 'package:dsh_app/ui/settings/settings_screen.dart';
import 'package:dsh_app/ui_config/ui_config_model.dart';
import 'package:dsh_app/ui_config/ui_config_parser.dart';
import 'package:dsh_app/ui_config/ui_config_schema.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('composed page resolver preserves session args, pages-only and Android links', () {
    final android = ProviderContainer(overrides: [appPageResolverProvider.overrideWithValue(pageForId)]);
    addTearDown(android.dispose);
    final route = android.read(appPageResolverProvider);
    expect(route('settings', null), isA<SettingsScreen>());
    final cordis = route('cordis', 'session-42') as CordisPage;
    expect(cordis.sessionId, 'session-42');
    expect(route('reference', 'session-42'), isNull);
    expect(route('does-not-exist', null), isNull);

    expect(route('phone-files', null), isNotNull);
    expect(route('system-actions', null), isNull);
  });

  test('every Android settings link still opens its page or row', () {
    expect(SettingsIndex.linkIds, containsAll(['phone', 'phone-unlocks', 'phone-confirm', 'phone-files']));
    for (final id in SettingsIndex.linkIds) {
      expect(pageLinkId(Uri.parse('dshgo://open/$id/')), id);
      expect(pageForId(id, 'session-42'), isNotNull, reason: id);
    }
    expect(pageLinkId(Uri.parse('dshgo://open/system-actions')), isNull);
  });

  test('the UI skill and the parser offer the same Android pages and keep valid actions', () {
    final schema = jsonDecode(File('assets/skills/dsh-go-ui/schema.json').readAsStringSync());
    expect(schema[r'$defs']['page']['enum'], orderedEquals(UiSchema.pages));
    final result = parseUiConfig('''
      {"version":1,"composer":{"quickActions":[
        {"label":"old","action":{"type":"open","page":"system-actions"}},
        {"label":"phone","action":{"type":"open","page":"phone"}}
      ]}}
    ''');
    expect(result.issues.single.pointer, '/composer/quickActions/0/action/page');
    expect(result.issues.single.fatal, isFalse);
    expect(result.config.quickActions!.single.action, const UiOpenAction('phone'));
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
                expect(ref.read(appPageResolverProvider)('settings', null), isNull);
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
