import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/performance/performance_state.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/share_code/conversation_share.dart';
import 'package:dsh_app/state/account/balance_state.dart';
import 'package:dsh_app/state/chat/chat_state.dart';
import 'package:dsh_app/state/engine/connection_state.dart';
import 'package:dsh_app/state/plugins/plugins_state.dart';
import 'package:dsh_app/state/session/sessions_state.dart';
import 'package:dsh_app/state/settings/settings_state.dart';
import 'package:dsh_app/ui/chat/chat_screen.dart';
import 'package:dsh_app/ui/replay/replay_page.dart';
import 'package:dsh_app/ui/settings/index/settings_pages.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _session = 'font-scale-regression';
const _prompt = 'A readable chat message.';
const _reply = 'A readable Markdown reply.';

Finder _paragraph(String text) => find.byWidgetPredicate(
  (widget) => widget is RichText && widget.text.toPlainText().trim() == text,
  description: 'rendered paragraph "$text"',
);

Widget _app(Widget home, {TextScaler? scaler}) => MaterialApp(
  theme: buildLightTheme(),
  localizationsDelegates: L10n.localizationsDelegates,
  supportedLocales: L10n.supportedLocales,
  locale: AppLocale.en,
  builder: scaler == null
      ? null
      : (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: scaler),
          child: child!,
        ),
  home: home,
);

/// System scaling on modern Android can depend on the font size.
class _NonlinearScaler extends TextScaler {
  const _NonlinearScaler();

  @override
  double scale(double fontSize) => fontSize <= 16 ? fontSize * 1.8 : fontSize + 12.8;

  @override
  double get textScaleFactor => 1.8;
}

class _TestPerformanceChannel extends PerformanceChannel {
  @override
  Future<PerformanceSnapshot> snapshot() async => const PerformanceSnapshot(loaded: true);

  @override
  Stream<PerformanceSnapshot> get changes => const Stream.empty();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'chat_text_scale': 0.5, 'fold_completed_turns': false});
    FlutterSecureStorage.setMockInitialValues({});
  });

  testWidgets('Chat follows live platform font changes and removes only the old size preference', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 720);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.platformDispatcher.textScaleFactorTestValue = 1;

    final container = ProviderContainer.test(
      overrides: [
        activeConnectionProvider.overrideWithValue(const AsyncData(null)),
        performanceChannelProvider.overrideWithValue(_TestPerformanceChannel()),
        officialMarketProvider.overrideWith((_) => throw StateError('offline widget test')),
        currentSessionProvider.overrideWithBuild((ref, notifier) => _session),
        localRuntimeProvider.overrideWithBuild((ref, notifier) => const LocalRuntimeState()),
        balanceProvider.overrideWithBuild((ref, notifier) => const BalanceState()),
        chatProvider(_session).overrideWithBuild(
          (ref, notifier) => ChatState(
            loading: false,
            title: 'Typography check',
            items: [
              UserChatItem(seq: 1, time: DateTime(2026), text: _prompt, images: const [], files: const []),
              const AssistantChatItem(id: 'a2', seq: 2, text: _reply, reasoning: '', isFinalAnswer: true),
            ],
          ),
        ),
      ],
    );
    await tester.runAsync(container.read(settingsProvider.notifier).reloadCredentials);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: _app(const ChatScreen(backdrop: false))),
    );
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).loaded, isTrue);
    expect(container.read(settingsProvider).foldCompletedTurns, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('chat_text_scale'), isFalse);
    expect(prefs.getBool('fold_completed_turns'), isFalse);

    for (final message in [_prompt, _reply]) {
      final paragraph = tester.renderObject<RenderParagraph>(_paragraph(message));
      expect(paragraph.textScaler.scale(16), 16);
    }
    final initialHeight = tester.getSize(_paragraph(_prompt)).height;

    tester.platformDispatcher.textScaleFactorTestValue = 1.8;
    await tester.pumpAndSettle();
    for (final message in [_prompt, _reply]) {
      final paragraph = tester.renderObject<RenderParagraph>(_paragraph(message));
      expect(paragraph.textScaler.scale(16), closeTo(28.8, 0.01));
    }
    expect(tester.getSize(_paragraph(_prompt)).height, greaterThan(initialHeight));
    expect(find.byType(EditableText).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Native replay preserves the system scaler rather than flattening it', (tester) async {
    const system = _NonlinearScaler();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 720);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        child: _app(
          ReplayPage(
            share: ConversationShare(
              title: 'Typography check',
              start: DateTime(2026),
              entries: const [UserEntry(t: 0, text: _prompt)],
            ),
            preview: true,
            autoplay: false,
          ),
          scaler: system,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final paragraph = tester.renderObject<RenderParagraph>(_paragraph(_prompt));
    expect(paragraph.textScaler, same(system));
  });

  test('The removed app-only text size is no longer indexed or linked', () {
    expect(SettingsIndex.spot('chat-text-size'), isNull);
    expect(settingsPageForLink('chat-text-size'), isNull);
  });
}
