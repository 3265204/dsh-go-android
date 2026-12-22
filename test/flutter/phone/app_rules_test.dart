import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/state/phone/phone_state.dart';
import 'package:dsh_app/state/plugins/ask_ai.dart';
import 'package:dsh_app/ui/phone/app_rules_page.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Controller extends PhoneController {
  _Controller(this.initial);
  final PhonePolicies initial;
  @override
  PhoneState build() => PhoneState(loaded: true, policies: initial);
}

const _defaults = {
  'denyPackages': ['demo.bank'],
  'confirmEveryWritePackages': ['demo.chat'],
};

Future<ProviderContainer> _render(WidgetTester tester, List<Object?> writes, {bool legacy = false}) async {
  SharedPreferences.setMockInitialValues({});
  const methods = MethodChannel('test/app-rules');
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(methods, (call) async {
    if (call.method == 'appRuleCandidates') return {'demo.news': 'News', 'demo.bank': 'Bank'};
    expect(call.method, 'setPolicies');
    writes.add(call.arguments);
    return true;
  });
  final initial = PhonePolicies.fromMap({
    ..._defaults,
    'defaults': _defaults,
    'confirmMode': 'always',
    'alwaysAllowEnabled': legacy,
    'alwaysAllowPackages': [if (legacy) 'demo.old'],
    'labels': {'demo.bank': 'Bank', 'demo.chat': 'Chat'},
  });
  final container = ProviderContainer(
    overrides: [
      phoneChannelProvider.overrideWithValue(PhoneChannel(methods: methods)),
      phoneProvider.overrideWith(() => _Controller(initial)),
      askAiAvailableProvider.overrideWithValue(false),
    ],
  );
  addTearDown(container.dispose);
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(theme: buildDarkTheme(), home: const PhoneAppRulesPage()),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Finder _key(String id) => find.byKey(ValueKey(id));
Future<void> _tap(WidgetTester tester, String id) async {
  await tester.ensureVisible(_key(id));
  await tester.pumpAndSettle();
  await tester.tap(_key(id));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('one editor adds apps and requires explicit confirmation before relaxing a rule', (tester) async {
    final writes = <Object?>[];
    final container = await _render(tester, writes);
    expect(_key('always-allow-switch'), findsNothing);
    expect(_key('rule-demo.chat'), findsOneWidget);
    expect(_key('rule-demo.bank'), findsNothing);
    await _tap(tester, 'app-rules-defaults');
    expect(_key('rule-demo.bank'), findsOneWidget);
    await _tap(tester, 'app-rules-add');
    final search = _key('app-rules-search');
    await tester.tap(search);
    await tester.pumpAndSettle();
    final field = tester.widget(search);
    for (final bottom in [100.0, 200.0, 300.0]) {
      tester.view.viewInsets = FakeViewPadding(bottom: bottom);
      await tester.pump();
      expect(tester.widget(search), same(field));
    }
    tester.view.resetViewInsets();
    await tester.enterText(search, 'new');
    await tester.pumpAndSettle();
    expect(_key('pick-demo.bank'), findsNothing);
    await _tap(tester, 'pick-demo.news');
    await _tap(tester, 'set-rule-deny');
    expect(writes.single, {
      'denyPackages': ['demo.bank', 'demo.news'],
      'confirmEveryWritePackages': ['demo.chat'],
    });
    expect(find.text('News'), findsOneWidget);
    await _tap(tester, 'rule-demo.news');
    await _tap(tester, 'set-rule-normal');
    expect(writes, hasLength(1));
    await _tap(tester, 'risk-confirm');
    expect(writes.last, _defaults);
    expect(container.read(phoneProvider).policies!.confirmMode, PhoneConfirmMode.always);
    expect(_key('rule-demo.news'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('by-app mode preserves package rules and is never inferred from a missing value', (tester) async {
    final writes = <Object?>[];
    final container = await _render(tester, writes);
    expect(PhonePolicies.fromMap({}).confirmMode, PhoneConfirmMode.ask);
    expect(PhoneStatus.fromMap({'confirmMode': 'byApp'}).confirmMode, PhoneConfirmMode.byApp);
    expect(await container.read(phoneProvider.notifier).setConfirmMode(PhoneConfirmMode.byApp), isTrue);
    expect(writes.single, {'confirmMode': 'byApp'});
    final policies = container.read(phoneProvider).policies!;
    expect(policies.ruleFor('demo.bank'), AppRule.deny);
    expect(policies.ruleFor('demo.chat'), AppRule.confirmEachStep);
    expect(policies.ruleFor('demo.news'), AppRule.normal);
  });

  testWidgets('silent mode is explicit and its wire write leaves existing rules untouched', (tester) async {
    final writes = <Object?>[];
    final container = await _render(tester, writes, legacy: true);
    final controller = container.read(phoneProvider.notifier);
    expect(PhonePolicies.fromMap({}).confirmMode, PhoneConfirmMode.ask);
    expect(PhonePolicies.fromMap({'confirmMode': 'unknown'}).confirmMode, PhoneConfirmMode.ask);
    expect(PhoneStatus.fromMap({'confirmMode': 'silent'}).confirmMode, PhoneConfirmMode.silent);
    expect(await controller.setConfirmMode(PhoneConfirmMode.silent), isTrue);
    expect(writes.single, {'confirmMode': 'silent'});
    final active = container.read(phoneProvider).policies!;
    expect(active.confirmMode, PhoneConfirmMode.silent);
    expect(active.ruleFor('demo.bank'), AppRule.deny);
    expect(active.ruleFor('demo.chat'), AppRule.confirmEachStep);
    expect(active.alwaysAllowPackages, ['demo.old']);
    expect(PhonePromptResult.fromMap({
      'decision': 'stopped',
      'reason': 'confirmation-suppressed',
      'presented': 'overlay',
    }).suppressed, isTrue);
    expect(const PhonePromptResult().suppressed, isFalse);
  });

  testWidgets('upgrading keeps legacy exemptions visible and mode changes preserve both lists', (tester) async {
    final writes = <Object?>[];
    final container = await _render(tester, writes, legacy: true);
    final controller = container.read(phoneProvider.notifier);
    expect(find.text(appL10n.phoneAlwaysAllowTitle), findsOneWidget);
    expect(await controller.setConfirmMode(PhoneConfirmMode.ask), isTrue);
    expect(writes.single, {'confirmMode': 'ask'});
    await _tap(tester, 'always-allow-switch');
    final policies = container.read(phoneProvider).policies!;
    expect(policies.ruleFor('demo.bank'), AppRule.deny);
    expect(policies.ruleFor('demo.chat'), AppRule.confirmEachStep);
    expect(policies.alwaysAllowEnabled, isFalse);
    expect(policies.alwaysAllowPackages, ['demo.old']);
    expect(writes.last, {
      'alwaysAllowEnabled': false,
      'alwaysAllowPackages': ['demo.old'],
    });
    expect(await controller.setAlwaysAllow(enabled: true, packages: ['demo.unrelated']), isFalse);
    expect(writes, hasLength(2));
    expect(tester.takeException(), isNull);
  });
}
