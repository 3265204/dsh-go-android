import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../state/engine/hosts_state.dart';
import './notify_channel.dart';

// 「时间到」 of a live card's countdown (lib/ui/chat/dsh_ui/dsh_ui_timer.dart),
// set with the system when the timer starts so it comes with DSH Go in the
// background or its process gone. Android schedules the alarms using the
// dsh/notify channel in notify/TimerAlarm.kt.

/// One timer's alarm; an equal one is not set twice.
typedef TimerAlarm = ({
  String id,
  DateTime at,
  String title,
  String text,

  /// What the lock screen shows instead of [title] and [text].
  String publicText,

  /// The Android channel's name, in the app's language.
  String channel,

  /// The conversation a tap opens; null: just the app.
  String? sessionId,
  String? host,
});

final _run = Random().nextInt(1 << 32).toRadixString(36);
var _count = 0;

/// An alarm id no other timer has, in this run or an earlier one whose alarm
/// may still be set.
String timerAlarmId() => '$_run-${_count++}';

/// The host whose conversation is on screen ([HostRef.encode]); null outside
/// the app's provider scope.
String? timerAlarmHost(BuildContext context) =>
    context.findAncestorWidgetOfExactType<UncontrolledProviderScope>()?.container.read(activeHostProvider).encode();

/// Where timers set their alarms; tests put in their own.
TimerAlarms timerAlarms = TimerAlarms();

class TimerAlarms {
  TimerAlarms({MethodChannel channel = const MethodChannel('dsh/notify')})
    : _channel = channel,
      _notify = NotifyChannel(methods: channel);

  static const _askedKey = 'timer_alarm_asked';

  final MethodChannel _channel;
  final NotifyChannel _notify;

  /// The ask under way. A timer started meanwhile waits its turn, then asks
  /// if it still needs to: the first may have ended without asking (its card
  /// was gone).
  Future<bool>? _asking;

  /// Replaces the alarm with the same id. Returns whether it was set.
  Future<bool> schedule(TimerAlarm alarm) => _call('scheduleTimer', {
    'id': alarm.id,
    'atMs': alarm.at.millisecondsSinceEpoch,
    'title': alarm.title,
    'text': alarm.text,
    'publicText': alarm.publicText,
    'channelName': alarm.channel,
    'sessionId': ?alarm.sessionId,
    'host': ?alarm.host,
  });

  /// Withdraws the alarm, and its notification if it already came.
  Future<void> cancel(String id) => _call('cancelTimer', {'id': id});

  /// If notifications are off, explain how to enable them once. Count only
  /// explanations that were actually shown while the timer was current.
  Future<bool> askOnce({required bool Function() current, required bool Function() explain}) {
    final previous = _asking;
    final turn = previous == null ? _ask(current, explain) : previous.then((_) => _ask(current, explain));
    _asking = turn.catchError((Object _) => false);
    return turn;
  }

  Future<bool> _ask(bool Function() current, bool Function() explain) async {
    final status = await _notify.status();
    if (!status.native) return false;
    if (status.enabled) return true;
    final prefs = await SharedPreferences.getInstance();
    if ((prefs.getBool(_askedKey) ?? false) || !current()) return false;
    if (explain()) await prefs.setBool(_askedKey, true);
    return false;
  }

  Future<bool> openSettings() => _notify.openSettings();

  Future<bool> _call(String method, Map<String, Object?> args) async {
    try {
      await _channel.invokeMethod<void>(method, args);
      return true;
    } on MissingPluginException {
      // No native side (tests, desktop): the card on screen is all there is.
      return false;
    } on PlatformException {
      // Not done (the system refused it): the card on screen still says it.
      return false;
    }
  }
}
