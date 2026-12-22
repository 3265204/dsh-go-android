import 'package:dsh_client/dsh_client.dart';

import '../notify/answer_native_request.dart';
import 'phone_channel.dart';

Future<PhoneConfirmMode> conversationPhoneMode(DshClient client, String sessionId) async {
  final generation = client.mux.generation;
  if (generation == null || sessionId.isEmpty) return PhoneConfirmMode.ask;
  try {
    final state = await client.projections(sessionId).timeout(const Duration(milliseconds: 1500));
    if (identical(generation, client.mux.generation)) return PhoneConfirmMode.forPreset(state?.permissionPreset);
  } catch (_) {}
  return PhoneConfirmMode.ask;
}

ApprovalDecision? automaticPhoneDecision(PhoneStatus status, ApprovalRequest request, PhoneConfirmMode mode) {
  if (!request.toolName.startsWith('mcp__phone__') || request.sessionId.isEmpty) return null;
  final run = request.raw['runId'];
  final matching = status.tasks.where(
    (task) => task.sessionId == request.sessionId && (run == null || task.runId == run),
  );
  final upgraded = run is String && run.isNotEmpty && matching.any((task) => task.active && task.waived);
  if (mode != PhoneConfirmMode.unrestricted && !upgraded) return null;
  if (!status.ready || !status.enabled || matching.any((task) => task.stopped || task.paused || task.finishing)) {
    return ApprovalDecision.reject;
  }
  return ApprovalDecision.allowOnce;
}

/// Answers one native phone card only in the generation that presented it.
Future<bool> answerPhoneApproval({
  required DshClient client,
  required MuxGeneration generation,
  required ApprovalRequest request,
  required ApprovalDecision decision,
  required bool Function() current,
}) async {
  if (decision != ApprovalDecision.allowOnce && decision != ApprovalDecision.reject) {
    return false;
  }
  return answerNativeRequest(
    client: client,
    generation: generation,
    eventId: request.eventId,
    outcome: {'kind': 'result', 'value': decision.wire},
    current: current,
  );
}
