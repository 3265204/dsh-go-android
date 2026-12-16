part of '../chat_screen.dart';

/// Applies the 对话字号 setting to chat content only (header and composer
/// keep the system size), on top of the system font scale.
class _ChatTextScale extends ConsumerWidget {
  const _ChatTextScale({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final factor = ref.watch(settingsProvider.select((s) => s.chatTextScale));
    if (factor == 1.0) return child;
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(textScaler: _ChatScaler(media.textScaler, factor)),
      child: child,
    );
  }
}

/// The chat size on top of the system's: Android 14 scales large text less
/// than small, and that curve is kept.
class _ChatScaler extends TextScaler {
  const _ChatScaler(this.base, this.factor);
  final TextScaler base;
  final double factor;

  @override
  double scale(double fontSize) => base.scale(fontSize) * factor;

  @override
  double get textScaleFactor => scale(1);

  @override
  bool operator ==(Object other) => other is _ChatScaler && other.base == base && other.factor == factor;

  @override
  int get hashCode => Object.hash(base, factor);
}
