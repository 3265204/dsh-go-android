/// Client for the DeepSeek Harness `dsh web` API (verified on 0.2.0-rc.2 and 0.2.1-rc.2).
///
/// Layers, lowest first:
/// * [DshCarrier] — pluggable transport: [DshHttpCarrier] over
///   [DshConnection] (launch-token login, session cookie, HTTP, WebSocket)
///   by default; additional implementations provide other transports.
/// * [DshRpc] — unary Typert Remote calls (`POST /api/<namespace>/<method>`
///   on HTTP).
/// * [DshMux] — logical streams + `$events` generations (`/api/remote.mux`
///   on HTTP).
/// * [DshClient] — sessions, prompts, history, live `watch()`, approvals,
///   models, provider key, custom providers (`llm-pi-ai` routes).
/// * [ChatTranscript] — optional reducer from events to chat items.
library;

export 'src/account/account_notifications_api.dart';
export 'src/runtime/exec_hosts_api.dart';
export 'src/session/agents_api.dart';
export 'src/session/agent_team_api.dart';
export 'src/core/carrier.dart';
export 'src/runtime/client_inventory_api.dart';
export 'src/core/connection.dart' hide DshEncodedJson;
export 'src/account/connectors_api.dart';
export 'src/plugins/cordis_api.dart';
export 'src/account/cot_translation_api.dart';
export 'src/plugins/custom_mcp_api.dart';
export 'src/session/deliverables.dart';
export 'src/account/deepseek_import_api.dart';
export 'src/account/device_hub_api.dart';
export 'src/runtime/dsh_go_api.dart';
export 'src/runtime/dsbot_api.dart';
export 'src/runtime/engine_settings_api.dart';
export 'src/runtime/editors_api.dart';
export 'src/core/endpoint_compat.dart' show OptionalEndpointSupport;
export 'src/core/errors.dart';
export 'src/runtime/features_api.dart';
export 'src/workspace/files_api.dart';
export 'src/workspace/media_meta.dart';
export 'src/session/goals_api.dart';
export 'src/session/messages_api.dart';
export 'src/plugins/mcp_servers_api.dart';
export 'src/core/models.dart';
export 'src/core/mux.dart';
export 'src/phone/phone_callback.dart';
export 'src/phone/phone_session.dart';
export 'src/plugins/plugin_config_api.dart';
export 'src/plugins/plugins_api.dart';
export 'src/account/providers_api.dart';
export 'src/workspace/references_api.dart';
export 'src/core/rpc.dart';
export 'src/runtime/runtime_capabilities.dart';
export 'src/runtime/schedule_list_api.dart';
export 'src/session/session_api.dart';
export 'src/session/conversation_continuation_api.dart';
export 'src/session/session_auto_resume_api.dart';
export 'src/session/session_deletion_api.dart';
export 'src/session/session_activation.dart';
export 'src/session/session_export.dart';
export 'src/account/speech_api.dart';
export 'src/account/subscriptions_api.dart';
export 'src/workspace/terminal_api.dart';
export 'src/session/timeline_api.dart';
export 'src/session/transcript.dart';
export 'src/workspace/workspace_api.dart';
export 'src/workspace/workspace_upload.dart';
export 'src/workspace/workspaces_api.dart';

export 'src/core/lifecycle_api.dart';
