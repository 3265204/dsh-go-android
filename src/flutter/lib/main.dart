import 'dart:async';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import './app.dart';
import './clipboard/clipboard_binding.dart' show ClipboardBinding;
import './links/page_links.dart';
import './ui/app_navigation.dart' show pageForId;
import './ui/plugins/plugin_app_policy.dart';
import './ui/chat/render/markdown_rich_fences.dart';
import './ui/chat/render/stream_repair.dart' show repairStreamingMarkdown;
import './ui/share/share_navigation.dart';
import './ui/share/share_panel.dart' show showSharePanel;

import './diagnostics/app_error_log.dart';
import './feel/feel.dart';
import './launch/launch_state.dart';
import './runtime/android_background_turns.dart';
import './runtime/local_paths.dart';
import './state/account/notify_state.dart' show appForegroundProvider, chatAlertsProvider;
import './state/chat/assistant_chat.dart';
import './state/chat/assistant_dictation.dart';
import './state/phone/phone_operator_state.dart';
import './state/settings/locale_state.dart';
import './ui/common/third_party_licenses.dart';
import './ui/settings/font_licenses.dart';
import './ui/theme/theme.dart';

Future<void> main() => _startApp();

Future<void> _startApp() async {
  ClipboardBinding();
  appErrorCapture.install();
  // The first frame is already in the chosen language (设置 → 语言), and is the launch
  // window's own picture (启动画面, lib/launch/launch_state.dart).
  await Future.wait([AppLanguageController.load(), LaunchController.begin(), LocalPaths.load()]);
  // MIT / OFL notices must ship with the APK, not just the sources.
  // 声音与触感: the stored choices and the launch sound first; the remaining 16 WAVs
  // and shader warmups defer until after the first frame / launch settles.
  unawaited(Feel.load(deferRest: true));
  registerThirdPartyLicenses();
  registerFontLicenses();
  // Edge-to-edge with transparent system bars; pages refine the icon brightness
  // through AnnotatedRegion(dshSystemOverlay(...)).
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(dshSystemOverlay(PlatformDispatcher.instance.platformBrightness));
  // The system assistant can start the process without attaching a Flutter view.
  // Its turns and the app must share the same engine, settings and phone task owners.
  final container = ProviderContainer(
    overrides: [
      ...appPluginOverrides,
      appPageResolverProvider.overrideWithValue(pageForId),
      sharePanelOpenerProvider.overrideWithValue(showSharePanel),
    ],
  );
  _attachAssistant(container);
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const MarkdownRichFences(child: DshApp()),
    ),
  );
  _scheduleDeferredWarmup();
}

void _attachAssistant(ProviderContainer container) {
  const channel = MethodChannel('dsh/assistant');
  final chat = AssistantChat(container, channel, repairStreaming: repairStreamingMarkdown);
  var listening = false;
  channel.setMethodCallHandler((call) async {
    if (call.method == 'transcribe') {
      final pcm = call.arguments;
      return pcm is Uint8List ? transcribeAssistant(pcm) : null;
    }
    if (call.method == 'send' && !listening) {
      final state = WidgetsBinding.instance.lifecycleState;
      if (state != AppLifecycleState.resumed && state != AppLifecycleState.inactive) {
        container.read(appForegroundProvider.notifier).set(false);
      }
      container.listen(phoneOperatorBridgeProvider, (_, _) {});
      // ChatAlertHost may never mount. The shared tracker also owns the phone turn-end listener.
      container.listen(chatAlertsProvider, (_, _) {});
      container.listen(androidBackgroundTurnsProvider, (_, _) {});
      listening = true;
    }
    return chat.handle(call);
  });
  unawaited(channel.invokeMethod<void>('ready').onError<MissingPluginException>((_, _) {}));
}

void _scheduleDeferredWarmup() {
  void runWarmup() {
    unawaited(Feel.loadRestSounds());
  }

  WidgetsBinding.instance.addPostFrameCallback((_) {
    final launch = LaunchController.active.value;
    if (launch == null || launch.phase == LaunchPhase.leaving || launch.phase == LaunchPhase.gone) {
      runWarmup();
      return;
    }
    void onLaunch() {
      if (launch.phase == LaunchPhase.leaving || launch.phase == LaunchPhase.gone) {
        launch.removeListener(onLaunch);
        runWarmup();
      }
    }

    launch.addListener(onLaunch);
  });
}
