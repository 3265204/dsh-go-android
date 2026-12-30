import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import './brief_notice.dart';

mixin FieldPaste<T extends StatefulWidget> on State<T> {
  int _pasteGeneration = 0;

  /// A late clipboard reply must not populate a different or disposed field.
  @protected
  Future<String?> readClipboard({void Function(String message)? say}) async {
    final request = ++_pasteGeneration;
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      return mounted && request == _pasteGeneration ? data?.text : null;
    } on PlatformException {
      if (mounted && request == _pasteGeneration) {
        final message = appL10n.statePasteFailed;
        if (say != null) {
          say(message);
        } else {
          ScaffoldMessenger.maybeOf(context)?.showBriefNotice(message);
        }
      }
      return null;
    }
  }

  @protected
  void cancelPaste() => _pasteGeneration++;
}
