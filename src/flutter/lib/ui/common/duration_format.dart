import '../../l10n/l10n.dart';

/// 静态时长:`0.3 秒`、`4.2 秒`、`47 秒`、`1 分 05 秒`、`1 小时 02 分`。
String formatSpan(Duration d) {
  final ms = d.inMilliseconds;
  if (ms < 0) return appL10n.activitySpanZero;
  if (ms < 100) return appL10n.activitySpanTiny;
  if (ms < 10000) {
    final text = (ms / 1000).toStringAsFixed(1);
    return appL10n.activitySpanSecondsText(text.endsWith('.0') ? text.substring(0, text.length - 2) : text);
  }
  final seconds = (ms / 1000).round();
  if (seconds < 60) return appL10n.activitySpanSeconds(seconds);
  if (seconds < 3600) {
    return appL10n.activitySpanMinutesSeconds(seconds ~/ 60, (seconds % 60).toString().padLeft(2, '0'));
  }
  final minutes = seconds ~/ 60;
  return appL10n.activitySpanHoursMinutes(minutes ~/ 60, (minutes % 60).toString().padLeft(2, '0'));
}

/// 走动的计时:`0:07`、`12:45`、`1:02:05`。
String formatClock(Duration d) {
  final total = d.isNegative ? 0 : d.inSeconds;
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = (total % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '$m:$s';
}
