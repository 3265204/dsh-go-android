part of '../chat_screen.dart';

/// The chat screen's composer, lent to plugin controls and capsules.
class _ChatComposerHost implements NativeComposerHost {
  _ChatComposerHost(this._state);

  final _ChatScreenState _state;

  @override
  String? get sessionId => _state.ref.read(currentSessionProvider);

  @override
  Object get draftOwner => _state._draftScope;

  @override
  String get draft => _state._input.text;

  @override
  void insert(String text) => _state._insertText(text);

  @override
  BuildContext? get context => _state.mounted ? _state.context : null;
}

/// 低余额横幅的位置:没有要说的时候是零高。
class _BalanceBannerSlot extends ConsumerWidget {
  const _BalanceBannerSlot();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final show = ref.watch(balanceProvider.select((b) => b.showBanner));
    if (!show) return const SizedBox(width: double.infinity);
    return const Padding(padding: EdgeInsets.only(bottom: 8), child: LowBalanceBanner());
  }
}
