import 'dart:async';

import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_test/flutter_test.dart';

/// Hermetic host for exercising the real RPC / mux framing on either protocol.
class ProtocolHost extends DshCarrier {
  ProtocolHost(this.hostVersion);
  @override
  String? hostVersion;
  @override
  String get kind => 'test';
  @override
  DshTracer? get tracer => null;
  final calls = <({String endpoint, Map<String, Object?> args})>[];
  final streams = <({String endpoint, Map<String, Object?> args})>[];
  final cancellations = <String>[];
  final links = <ProtocolLink>[];
  FutureOr<RpcResult> Function(String, Map<String, Object?>)? respond;
  List<Object?> Function(String)? frames;

  @override
  Future<RpcResult> call(
    String endpoint,
    Map<String, Object?> args, {
    Duration? timeout,
  }) async {
    calls.add((endpoint: endpoint, args: args));
    return await respond!(endpoint, args);
  }

  @override
  Future<DshMuxLink> openLink(MuxOptions options) async {
    final link = ProtocolLink(this);
    links.add(link);
    return link;
  }

  @override
  Future<void> close() async {}
}

class ProtocolLink extends Fake implements DshMuxLink {
  ProtocolLink(this.host);
  final ProtocolHost host;
  late DshMuxFrameHandler _frame;
  late DshMuxLossHandler _lost;

  @override
  void start({
    required DshMuxFrameHandler onFrame,
    required DshMuxLossHandler onLost,
  }) {
    _frame = onFrame;
    _lost = onLost;
  }

  @override
  void open(String streamId, String endpoint, Map<String, Object?> payload) {
    if (endpoint != hostEventsEndpoint) {
      host.streams.add((
        endpoint: endpoint,
        args: payload['args']! as Map<String, Object?>,
      ));
    }
    scheduleMicrotask(() {
      final values = endpoint == hostEventsEndpoint
          ? [
              {'type': 'ready', 'clientId': 'test'},
            ]
          : host.frames!(endpoint);
      for (final value in values) {
        _frame({'type': 'item', 'streamId': streamId, 'value': value});
      }
      if (endpoint != hostEventsEndpoint)
        _frame({'type': 'end', 'streamId': streamId});
    });
  }

  void disconnect() =>
      _lost(const DshCarrierLostException('disconnected'), null);

  @override
  void cancel(String streamId) => host.cancellations.add(streamId);
  @override
  Future<void> close(int code, String reason) async {}
}
