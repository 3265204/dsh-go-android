import 'dart:async';

import 'package:dsh_app/ui/common/field_paste.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _Field extends StatefulWidget {
  const _Field();
  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> with FieldPaste<_Field> {
  Future<String?> paste() => readClipboard();
  void changeTarget() => cancelPaste();
  @override
  Widget build(BuildContext context) => const SizedBox();
}

void main() {
  testWidgets('only an explicit paste into the current field can return text', (tester) async {
    final reads = <Completer<Map<String, String>>>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method != 'Clipboard.getData') return null;
      final read = Completer<Map<String, String>>();
      reads.add(read);
      return read.future;
    });
    await tester.pumpWidget(const _Field());
    final field = tester.state<_FieldState>(find.byType(_Field));
    expect(reads, isEmpty);
    final previous = field.paste();
    field.changeTarget();
    reads.single.complete({'text': 'old'});
    await tester.pump();
    expect(await previous, isNull);
    final current = field.paste();
    reads.last.complete({'text': ' keep whitespace '});
    await tester.pump();
    expect(await current, ' keep whitespace ');
    final last = field.paste();
    await tester.pumpWidget(const SizedBox());
    reads.last.complete({'text': 'late'});
    await tester.pump();
    expect(await last, isNull);
    expect(reads, hasLength(3));
  });
}
