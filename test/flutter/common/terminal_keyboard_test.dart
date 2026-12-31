import 'package:dsh_app/ui/terminal/terminal_keyboard.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late TerminalKeyboardState state;
  late List<String> output;

  Future<void> open(WidgetTester tester) async {
    output = [];
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      TerminalKeyboard(
        focusNode: focus,
        enabled: true,
        onText: output.add,
        onEnter: () => output.add('<enter>'),
        onComposing: (_) {},
        onBackspace: () => output.add('<delete>'),
        child: Focus(focusNode: focus, child: const SizedBox()),
      ),
    );
    focus.requestFocus();
    await tester.pump();
    state = tester.state(find.byType(TerminalKeyboard));
    expect(tester.testTextInput.setClientArgs?['enableDeltaModel'], isTrue);
  }

  TextEditingDelta type(
    String old,
    String text, {
    TextRange composing = TextRange.empty,
  }) => TextEditingDeltaInsertion(
    oldText: old,
    textInserted: text,
    insertionOffset: old.length,
    selection: TextSelection.collapsed(offset: old.length + text.length),
    composing: composing,
  );

  void send(List<TextEditingDelta> edits) =>
      state.updateEditingValueWithDeltas(edits);

  testWidgets(
    'Android keeps an earlier insertion while the keyboard reset is in flight',
    (tester) async {
      await open(tester);
      send([type('  ', 'g')]);
      send([type('  g', 'i'), type('  gi', 't ')]);
      send([type('  ', '-')]);
      send([type('  -', '-')]);
      send([type('  --', 'version\r\n')]);
      expect(output.join(), 'git --version<enter>');
    },
  );

  testWidgets(
    'committing a candidate sends only the new word, including a selection-only commit',
    (tester) async {
      await open(tester);
      send([type('  ', 'echo ')]);
      send([
        type('  echo ', 'n', composing: const TextRange(start: 7, end: 8)),
      ]);
      send([
        type('  echo n', 'i', composing: const TextRange(start: 7, end: 9)),
      ]);
      expect(state.composing, isTrue);
      expect(output, ['echo ']);
      send([
        const TextEditingDeltaReplacement(
          oldText: '  echo ni',
          replacedRange: TextRange(start: 7, end: 9),
          replacementText: '你',
          composing: TextRange.empty,
          selection: TextSelection.collapsed(offset: 8),
        ),
      ]);
      send([type('  ', '好', composing: const TextRange(start: 2, end: 3))]);
      send([
        const TextEditingDeltaNonTextUpdate(
          oldText: '  好',
          composing: TextRange.empty,
          selection: TextSelection.collapsed(offset: 3),
        ),
      ]);
      expect(output.join(), 'echo 你好');
      expect(state.composing, isFalse);
    },
  );

  testWidgets(
    'delete one grapheme, preserve repeated input and accept full-value updates',
    (tester) async {
      await open(tester);
      send([type('  ', 'a🧑‍💻')]);
      send([
        const TextEditingDeltaDeletion(
          oldText: '  a🧑‍💻',
          deletedRange: TextRange(start: 3, end: 8),
          composing: TextRange.empty,
          selection: TextSelection.collapsed(offset: 3),
        ),
      ]);
      send([type('  ', 'x')]);
      send([type('  ', 'x')]);
      state.updateEditingValue(const TextEditingValue(text: '  test\n'));
      state.updateEditingValue(const TextEditingValue(text: ' '));
      expect(output.join(), 'a🧑‍💻<delete>xxtest<enter><delete>');
    },
  );

  testWidgets('replacement does not split a shared surrogate pair', (
    tester,
  ) async {
    await open(tester);
    send([type('  ', '😁')]);
    send([
      const TextEditingDeltaReplacement(
        oldText: '  😁',
        replacedRange: TextRange(start: 2, end: 4),
        replacementText: '😅',
        composing: TextRange.empty,
        selection: TextSelection.collapsed(offset: 4),
      ),
    ]);
    expect(output.join(), '😁<delete>😅');
  });

  testWidgets(
    'flushing a composition and a late non-text update do not send it twice',
    (tester) async {
      await open(tester);
      send([type('  ', 'git', composing: const TextRange(start: 2, end: 5))]);
      state.flushComposing();
      send([
        const TextEditingDeltaNonTextUpdate(
          oldText: '  git',
          composing: TextRange.empty,
          selection: TextSelection.collapsed(offset: 5),
        ),
      ]);
      expect(output, ['git']);
    },
  );
}
