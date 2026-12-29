import 'dart:async';

import 'package:dsh_app/runtime/runtime_bridge.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/share_code/guest_fs.dart';
import 'package:dsh_app/state/engine/connection_state.dart';
import 'package:dsh_app/state/settings/settings_state.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _Runtime extends LocalRuntimeController {
  static LocalRuntimeState _running(String token) => LocalRuntimeState(
    loaded: true,
    status: RuntimeStatus(phase: RuntimePhase.running, baseUrl: 'http://localhost', token: token),
  );

  @override
  LocalRuntimeState build() => _running('first');

  void restart() => state = _running('second');
}

class _Carrier extends DshCarrier {
  final links = <_Link>[];
  @override
  String get kind => 'test';
  @override
  DshTracer? get tracer => null;
  @override
  Future<RpcResult> call(String endpoint, Map<String, Object?> args, {Duration? timeout}) =>
      throw StateError('Unexpected call to $endpoint');
  @override
  Future<DshMuxLink> openLink(MuxOptions options) async {
    final link = _Link();
    links.add(link);
    return link;
  }

  @override
  Future<void> close() async {}
}

class _Link extends Fake implements DshMuxLink {
  late DshMuxFrameHandler _frame;
  late DshMuxLossHandler _lost;
  late String _events;
  bool closed = false;

  @override
  void start({required DshMuxFrameHandler onFrame, required DshMuxLossHandler onLost}) {
    _frame = onFrame;
    _lost = onLost;
  }

  @override
  void open(String streamId, String endpoint, Map<String, Object?> payload) {
    if (endpoint != hostEventsEndpoint) throw StateError('Unexpected stream $endpoint');
    _events = streamId;
  }

  void ready() => _frame({
    'type': 'item',
    'streamId': _events,
    'value': {'type': 'ready', 'clientId': 'test'},
  });

  void disconnect() => _lost(const DshCarrierLostException('disconnected'), null);

  @override
  Future<void> close(int code, String reason) async => closed = true;
}

ProviderContainer _listen(LocalClientConnector connect, {_Runtime? runtime}) {
  final container = ProviderContainer.test(
    retry: (_, _) => null,
    overrides: [
      localRuntimeProvider.overrideWith(() => runtime ?? _Runtime()),
      localClientConnectorProvider.overrideWithValue(connect),
      settingsProvider.overrideWithBuild((ref, notifier) => const AppSettings(loaded: true)),
      guestFsProvider.overrideWith((ref) async => null),
    ],
  );
  container.listen(localConnectionProvider, (_, _) {});
  return container;
}

Future<void> _resume(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pump();
  await tester.pump(Duration.zero);
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('resuming retries a failed connection after automatic retries have stopped', (tester) async {
    final carrier = _Carrier();
    var attempts = 0;
    final container = _listen(({required baseUri, required token}) async {
      if (++attempts == 1) throw const DshTransportException('engine not ready');
      return DshClient.withCarrier(carrier);
    });
    await tester.pump();
    expect(container.read(localConnectionProvider).hasError, isTrue);
    await _resume(tester);
    expect(attempts, 2);
    carrier.links.single.ready();
    await tester.pump();
    expect(container.read(localConnectionProvider).requireValue?.client.mux.state, DshConnectionState.connected);
    await _resume(tester);
    expect(attempts, 2);
    expect(carrier.links, hasLength(1));
  });

  testWidgets('resume skips reconnect backoff without replacing a handshake in progress', (tester) async {
    final carrier = _Carrier();
    final client = DshClient.withCarrier(carrier, muxOptions: const MuxOptions(retryCaps: [Duration(seconds: 10)]));
    final container = _listen(({required baseUri, required token}) async => client);
    await tester.pump();
    carrier.links.single.ready();
    await tester.pump();
    carrier.links.single.disconnect();
    expect(client.mux.state, DshConnectionState.reconnecting);
    await _resume(tester);
    expect(carrier.links, hasLength(2));
    final reconnect = carrier.links.last;
    await _resume(tester);
    expect(reconnect.closed, isFalse);
    expect(carrier.links, hasLength(2));
    reconnect.ready();
    await tester.pump();
    expect(container.read(localConnectionProvider).requireValue?.client, same(client));
    expect(client.mux.generation?.number, 2);
  });

  testWidgets('a restarted engine does not expose the closed client while waiting for its replacement', (tester) async {
    final runtime = _Runtime();
    final old = _Carrier();
    final next = _Carrier();
    final replacement = Completer<DshClient>();
    final container = _listen(
      ({required baseUri, required token}) async => token == 'first' ? DshClient.withCarrier(old) : replacement.future,
      runtime: runtime,
    );
    await tester.pump();
    old.links.single.ready();
    await tester.pump();
    runtime.restart();
    await tester.pump();
    expect(old.links.single.closed, isTrue);
    expect(container.read(activeConnectionProvider).value, isNull);
    expect(container.read(localConnectionProvider).isLoading, isTrue);
    final pending = container.read(localConnectionProvider.future);
    replacement.complete(DshClient.withCarrier(next));
    await tester.pump();
    next.links.single.ready();
    await tester.pump();
    expect((await pending)?.client.carrier, same(next));
    expect(container.read(activeConnectionProvider).requireValue?.client.carrier, same(next));
  });

  testWidgets('failure of a replacement connection cannot restore the retired client', (tester) async {
    final runtime = _Runtime();
    final old = _Carrier();
    final replacement = _Carrier();
    var attempts = 0;
    final container = _listen(({required baseUri, required token}) async {
      if (token == 'first') return DshClient.withCarrier(old);
      if (++attempts == 1) throw const DshTransportException('not ready');
      return DshClient.withCarrier(replacement);
    }, runtime: runtime);
    await tester.pump();
    old.links.single.ready();
    await tester.pump();
    runtime.restart();
    await tester.pump(Duration.zero);
    final failed = container.read(activeConnectionProvider);
    expect(failed.hasError, isTrue);
    expect(failed.value, isNull);
    await _resume(tester);
    replacement.links.single.ready();
    await tester.pump();
    expect(container.read(activeConnectionProvider).requireValue?.client.carrier, same(replacement));
    expect(old.links.single.closed, isTrue);
  });
}
