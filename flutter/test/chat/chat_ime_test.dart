import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/performance/performance_state.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/account/balance_state.dart';
import 'package:dsh_app/state/chat/chat_state.dart';
import 'package:dsh_app/state/engine/connection_state.dart';
import 'package:dsh_app/state/plugins/plugins_state.dart';
import 'package:dsh_app/state/session/sessions_state.dart';
import 'package:dsh_app/state/settings/settings_state.dart';
import 'package:dsh_app/ui/chat/chat_screen.dart';
import 'package:dsh_app/ui/chat/chat_header.dart';
import 'package:dsh_app/ui/chat/chat_list.dart';
import 'package:dsh_app/ui/chat/composer.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _session = 'ime';
const _prompt = 'A readable chat message.';
const _reply = 'A readable Markdown reply.';

Widget _app(Widget home) => MaterialApp(
  theme: buildLightTheme(),
  localizationsDelegates: L10n.localizationsDelegates,
  supportedLocales: L10n.supportedLocales,
  locale: AppLocale.en,
  home: home,
);

class _TestPerformanceChannel extends PerformanceChannel {
  @override
  Future<PerformanceSnapshot> snapshot() async => const PerformanceSnapshot(loaded: true);

  @override
  Stream<PerformanceSnapshot> get changes => const Stream.empty();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  testWidgets('keyboard animation keeps chat history and the composing draft stable', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 760);
    addTearDown(tester.view.reset);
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
            title: 'Keyboard check',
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

    final field = find.byType(EditableText).hitTestable();
    await tester.tap(field);
    await tester.pump();
    final editor = tester.widget<EditableText>(field);
    const composing = TextEditingValue(
      text: '你好pin',
      selection: TextSelection.collapsed(offset: 5),
      composing: TextRange(start: 2, end: 5),
    );
    tester.testTextInput.updateEditingValue(composing);
    await tester.pump();
    final counts = <Type, int>{};
    final prior = debugOnRebuildDirtyWidget;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      counts.update(element.widget.runtimeType, (v) => v + 1, ifAbsent: () => 1);
      prior?.call(element, builtOnce);
    };
    try {
      for (var i = 1; i <= 20; i++) {
        tester.view.viewInsets = FakeViewPadding(bottom: 15.0 * i);
        await tester.pump(const Duration(milliseconds: 12));
      }
    } finally {
      debugOnRebuildDirtyWidget = prior;
    }
    // Scaffold still resizes, but its contents are no longer recreated per pixel.
    expect(counts[Scaffold], greaterThan(0));
    for (final type in [ChatScreen, ChatList, ChatHeader, Composer, TextField]) {
      expect(counts[type] ?? 0, 0, reason: 'rebuilds of $type');
    }
    expect(editor.focusNode.hasFocus, isTrue);
    expect(tester.widget<EditableText>(field).controller, same(editor.controller));
    expect(editor.controller.value, composing);
    expect(tester.getBottomLeft(field).dy, lessThanOrEqualTo(460));
    expect(tester.widget<EditableText>(field).maxLines, 6);

    // Taller keyboards still reduce the editor line cap; closing restores it.
    tester.view.viewInsets = const FakeViewPadding(bottom: 520);
    await tester.pump();
    expect(tester.widget<EditableText>(field).maxLines, 4);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(field).maxLines, 6);
    expect(tester.widget<EditableText>(field).controller.value, composing);

    tester.view.physicalSize = const Size(760, 360);
    tester.view.viewInsets = const FakeViewPadding(bottom: 200);
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(field).maxLines, 2);
    expect(tester.getBottomLeft(field).dy, lessThanOrEqualTo(160));
    expect(tester.takeException(), isNull);
  });
}
