// Debug entry point for run_dnd.py. It never enables phone control or starts a task.
import 'dart:convert';
import 'dart:io';

import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/runtime/runtime_bridge.dart';
import 'package:dsh_app/state/phone/phone_state.dart';
import 'package:dsh_app/ui/phone/dnd_mode_page.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kDebugMode || (await RuntimeBridge().status()).documentsAuthority != 'dsh.go.android.test.documents') return;
  final cache = await getTemporaryDirectory();
  final report = <String, Object>{'ok': false};
  final samples = <String, List<int>>{};
  var stage = 'startup';
  var uiFailed = false;
  FlutterError.onError = (_) => uiFailed = true;

  void require(bool valid) {
    if (!valid || uiFailed) throw StateError(stage);
  }

  Future<T> measure<T>(String key, Future<T> Function() operation) async {
    stage = key;
    final watch = Stopwatch()..start();
    final value = await operation();
    (samples[key] ??= []).add(watch.elapsedMicroseconds);
    return value;
  }

  try {
    final scope = ProviderContainer();
    final channel = scope.read(phoneChannelProvider);
    final initial = await channel.status();
    final bg = initial.background;
    require(initial.ready && !initial.enabled && !initial.anyTaskBusy && bg.androidOk);
    require(bg.privileged != null && bg.effectiveMode == PhonePrivilegedMode.off && !bg.keep.enabled);
    require(bg.viewport != null && bg.parallelism != null && bg.previewVersion == 1);
    runApp(
      UncontrolledProviderScope(
        container: scope,
        child: MaterialApp(
          theme: buildLightTheme(),
          locale: AppLocale.zhCN,
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: const PhoneDndPage(),
        ),
      ),
    );
    await WidgetsBinding.instance.endOfFrame;
    final controller = scope.read(phoneProvider.notifier);
    PhoneState current() => scope.read(phoneProvider);
    for (var i = 0; i < 100 && current().policies == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    require(current().status.ready && current().policies?.pauseBackgroundOnScreenOffReading != null);
    final original = current().policies!;
    final pause = original.pauseBackgroundOnScreenOff;
    for (var i = 0; i < 24; i++) {
      final status = await measure('status', channel.status);
      require(status.ready && !status.enabled && !status.anyTaskBusy && !status.background.effectiveReady);
      for (final labels in [i.isEven, i.isOdd]) {
        final policy = await measure(
          labels ? 'policies' : 'switchRead',
          () => channel.getPolicies(includeLabels: labels),
        );
        require(
          policy != null && policy.pauseBackgroundOnScreenOffReading == current().policies!.pauseBackgroundOnScreenOff,
        );
        require(labels ? mapEquals(policy!.labels, original.labels) : policy!.labels.isEmpty);
      }
      final enabled = i.isEven ? !pause : pause;
      require(await measure('screenOff', () => controller.setPauseBackgroundOnScreenOff(enabled)));
      require(current().policies!.pauseBackgroundOnScreenOffReading == enabled);
      require(mapEquals(current().policies!.labels, original.labels));
      final preset = i.isEven ? PhoneBackgroundViewport.landscape : PhoneBackgroundViewport.portrait;
      require((await measure('viewport', () => controller.setBackgroundViewport(preset))).ok);
      final limit = 1 + i % 3;
      require((await measure('parallel', () => controller.setBackgroundParallelLimit(limit))).ok);
      final preview = i.isEven ? !bg.previewEnabled : bg.previewEnabled;
      require(await measure('preview', () => controller.setBackgroundPreview(preview)));
      final actual = (await channel.status()).background;
      require(
        actual.viewport == preset && actual.parallelism?.configuredLimit == limit && actual.previewEnabled == preview,
      );
      require(actual.effectiveMode == PhonePrivilegedMode.off && !actual.keep.enabled);
    }
    stage = 'restore';
    require((await controller.setBackgroundViewport(bg.viewport!)).ok);
    require((await controller.setBackgroundParallelLimit(bg.parallelism!.configuredLimit)).ok);
    final provider = bg.shizuku;
    final absent = !provider.installed && !provider.running && !provider.granted && provider.provider != 'sui';
    report['missingProviderChecked'] = absent;
    if (absent) {
      stage = 'missingProvider';
      require(!(await controller.setPrivilegedMode(PhonePrivilegedMode.shizuku)).ok);
      final after = (await channel.status()).background;
      require(!after.effectiveReady && !after.keep.enabled);
    }
    stage = 'close';
    require((await controller.setPrivilegedMode(PhonePrivilegedMode.off)).ok);
    await WidgetsBinding.instance.endOfFrame;
    final last = await channel.status();
    require(
      last.ready && !last.enabled && !last.anyTaskBusy && last.background.effectiveMode == PhonePrivilegedMode.off,
    );
    require(!last.background.keep.enabled && last.background.previewEnabled == bg.previewEnabled);
    require((await channel.getPolicies())?.pauseBackgroundOnScreenOffReading == pause);
    report['ok'] = true;
  } catch (_) {
    report['failedAt'] = stage;
  }
  report['microseconds'] = {for (final entry in samples.entries) entry.key: _summary(entry.value)};
  final file = File('${cache.path}/dnd-result.json');
  await (await File('${file.path}.tmp').writeAsString(jsonEncode(report))).rename(file.path);
}

Map<String, int> _summary(List<int> values) {
  values.sort();
  int percentile(double p) => values[(values.length * p).ceil() - 1];
  return {'count': values.length, 'p50': percentile(.50), 'p95': percentile(.95), 'max': values.last};
}
