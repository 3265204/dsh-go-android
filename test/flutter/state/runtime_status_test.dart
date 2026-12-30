import 'dart:async';

import 'package:dsh_app/runtime/runtime_bridge.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Bridge extends Fake implements RuntimeBridge {
  var snapshot = Completer<RuntimeStatus>();
  final updates = StreamController<RuntimeEvent>.broadcast(sync: true);

  @override
  Stream<RuntimeEvent> get events => updates.stream;

  @override
  Future<RuntimeStatus> status() => snapshot.future;

  @override
  Future<void> reset({ResetKeep keep = const ResetKeep()}) async {}

  @override
  Future<RuntimeLogSnapshot> logSnapshot({int lines = 300}) async => const RuntimeLogSnapshot([], 0);
}

void main() {
  late _Bridge bridge;
  late ProviderContainer container;
  const started = RuntimeStatusEvent(RuntimeStatus(phase: RuntimePhase.running));

  setUp(() {
    bridge = _Bridge();
    addTearDown(bridge.updates.close);
    container = ProviderContainer.test(overrides: [runtimeBridgeProvider.overrideWithValue(bridge)]);
    container.read(localRuntimeProvider);
  });

  test('a late missing-channel reply cannot mark a running runtime unavailable', () async {
    bridge.updates.add(started);
    bridge.snapshot.completeError(MissingPluginException());
    await container.pump();
    final state = container.read(localRuntimeProvider);
    expect(state.available, isTrue);
    expect(state.status.phase, RuntimePhase.running);
  });

  test('a live status restores availability after the initial channel failed', () async {
    bridge.snapshot.completeError(MissingPluginException());
    await container.pump();
    expect(container.read(localRuntimeProvider).available, isFalse);
    bridge.updates.add(started);
    final state = container.read(localRuntimeProvider);
    expect(state.available, isTrue);
    expect(state.loaded, isTrue);
    expect(state.status.phase, RuntimePhase.running);
  });

  test('a successful snapshot also restores availability without an event', () async {
    bridge.snapshot.completeError(MissingPluginException());
    await container.pump();
    expect(container.read(localRuntimeProvider).available, isFalse);
    bridge.snapshot = Completer<RuntimeStatus>()..complete(const RuntimeStatus(phase: RuntimePhase.running));
    await container.read(localRuntimeProvider.notifier).reset();
    final state = container.read(localRuntimeProvider);
    expect(state.available, isTrue);
    expect(state.status.phase, RuntimePhase.running);
  });

  test('late successes cannot restore a stopped engine or erase current install progress', () async {
    bridge.updates.add(const RuntimeStatusEvent(RuntimeStatus(phase: RuntimePhase.installing)));
    const progress = RuntimeProgressEvent(step: 'install', done: 3, total: 5);
    bridge.updates.add(progress);
    bridge.snapshot.complete(const RuntimeStatus(phase: RuntimePhase.running));
    await container.pump();
    final installing = container.read(localRuntimeProvider);
    expect(installing.status.phase, RuntimePhase.installing);
    expect(installing.progress, same(progress));

    bridge.updates.add(const RuntimeStatusEvent(RuntimeStatus(phase: RuntimePhase.installed)));
    final stopped = container.read(localRuntimeProvider);
    expect(stopped.available, isTrue);
    expect(stopped.status.phase, RuntimePhase.installed);
    expect(stopped.progress, isNull);
  });

  test('a newer missing channel beats an older successful snapshot until a real status arrives', () async {
    final first = bridge.snapshot;
    bridge.snapshot = Completer<RuntimeStatus>();
    final reset = container.read(localRuntimeProvider.notifier).reset();
    await container.pump();
    bridge.snapshot.completeError(MissingPluginException());
    await reset;
    first.complete(const RuntimeStatus(phase: RuntimePhase.running));
    await container.pump();
    expect(container.read(localRuntimeProvider).available, isFalse);
    expect(container.read(localRuntimeProvider).status.phase, isNot(RuntimePhase.running));
    bridge.updates.add(const RuntimeStatusEvent(RuntimeStatus(phase: RuntimePhase.error)));
    final latest = container.read(localRuntimeProvider);
    expect(latest.available, isTrue);
    expect(latest.status.phase, RuntimePhase.error);
  });
}
