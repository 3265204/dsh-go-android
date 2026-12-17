part of './chat_state.dart';

/// A Remote operation is not a native command id. In particular, do not
/// pair it by name with a concurrent command/run from another device.
class CompactNotice extends CommandNotice {
  CompactNotice(String requestId, String text, {super.done, super.success = false, this.neutral = false, this.action})
    : super(id: 'compact-$requestId', name: 'compact', text: text);

  final bool neutral;
  final ({String label, void Function() invoke})? action;
}
