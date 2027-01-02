import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/ui/settings/assistant_settings_tile.dart';
import 'package:dsh_app/ui/settings/settings_widgets.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _channel = MethodChannel('dsh/app');
const _preference = 'assistant_attach_screen';

Future<void> _show(WidgetTester tester, {required bool supported, Map<String, Object> initial = const {}}) async {
  SharedPreferences.setMockInitialValues(initial);
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(_channel, (call) async {
    return switch (call.method) {
      'isDefaultAssistant' => true,
      'supportsAssistantScreenContext' => supported,
      _ => throw MissingPluginException(),
    };
  });
  addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
  await tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(),
      home: const Scaffold(body: SingleChildScrollView(child: AssistantSettingsTile(tint: 5))),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the default assistant only preselects screenshots after an explicit opt-in', (tester) async {
    await _show(tester, supported: true);
    final prefs = await SharedPreferences.getInstance();
    final toggle = find.byType(SettingsSwitchTile);
    expect(find.text(appL10n.hubSettingsAssistantActive), findsOneWidget);
    expect(find.text(appL10n.hubSettingsAssistantAttachScreenHint), findsOneWidget);
    expect(tester.widget<SettingsSwitchTile>(toggle).value, isFalse);
    expect(prefs.containsKey(_preference), isFalse);
    await tester.tap(find.text(appL10n.hubSettingsAssistantAttachScreen));
    await tester.pumpAndSettle();
    await prefs.reload();
    expect(prefs.getBool(_preference), isTrue);
    expect(tester.widget<SettingsSwitchTile>(toggle).value, isTrue);
  });

  testWidgets('the legacy preference never enables automatic screenshot attachments', (tester) async {
    await _show(tester, supported: true, initial: {'assistant_screen_text': true});
    final prefs = await SharedPreferences.getInstance();
    expect(tester.widget<SettingsSwitchTile>(find.byType(SettingsSwitchTile)).value, isFalse);
    expect(prefs.containsKey(_preference), isFalse);
    expect(prefs.getBool('assistant_screen_text'), isTrue);
  });

  testWidgets('a saved choice can be turned off on a narrow screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _show(tester, supported: true, initial: {_preference: true});
    final toggle = find.byType(SettingsSwitchTile);
    expect(tester.widget<SettingsSwitchTile>(toggle).value, isTrue);
    await tester.tap(find.text(appL10n.hubSettingsAssistantAttachScreen));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    expect(prefs.getBool(_preference), isFalse);
    expect(tester.widget<SettingsSwitchTile>(toggle).value, isFalse);
  });

  testWidgets('the assistant picker stays available on devices without screenshot support', (tester) async {
    await _show(tester, supported: false, initial: {_preference: true});
    expect(find.text(appL10n.hubSettingsAssistantActive), findsOneWidget);
    expect(find.byType(SettingsSwitchTile), findsNothing);
    expect((await SharedPreferences.getInstance()).getBool(_preference), isTrue);
  });
}
