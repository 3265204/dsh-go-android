import './ansi.dart';
import './redact.dart';

final _hostLine = RegExp(r'^(\[mono=\d{1,20}ms\] \[dsh-app\] )(.+)$');
final _safeEvent = RegExp(
  r'^(?:'
  r'launch method: (?:proot|direct-glibc|tawcroot|native)(?: \(safe recovery\))?|'
  r'install (?:verify|extract|activate|sync): \d+ ms|'
  r'runtime ready in \d+s|'
  r'startup: (?:app \d+ ms, )?prepare \d+ ms, dsh \d+ ms|'
  r'DSH exited with code -?\d+|'
  r'classified as (?:launchFailed|startupFailed|crashedEarly|crashedLate|killed|noSpace)'
  r'(?: \(safe mode\))?; consecutive failures: \d+|'
  r'killed from outside; restarting in \d+s|'
  r'log queue dropped: disk=\d+ delivery=\d+|'
  r'restarting in safe mode|'
  r'upgrading engine; preserving installed Linux system and user tools'
  r')$',
);
const _eventLabels = {
  'DSH is listening at ': 'DSH listening locally',
  'unpacking runtime ': 'unpacking runtime',
  'install assets: ': 'installing bundled assets',
  'install failed:': 'runtime installation failed',
  'start failed:': 'runtime startup failed',
  'direct fallback:': 'direct launch fallback',
  'tawcroot fallback:': 'tawcroot fallback',
  'tawcroot launch failed ': 'tawcroot launch failed',
  'direct launch failed ': 'direct launch failed',
  'reset failed:': 'runtime reset failed',
  'safe mode: booting profile ': 'starting safe mode',
};

/// Guest stdout or exception details may contain prompts, paths or credentials.
/// Only known host lifecycle events enter the shareable log, not raw payloads.
String diagnosticRuntimeLog(Iterable<String> lines) {
  final out = StringBuffer();
  var skipped = 0;
  for (final raw in lines) {
    final match = raw.length > maxLineLength ? null : _hostLine.firstMatch(stripAnsi(raw));
    final body = match?[2];
    if (body != null && _safeEvent.hasMatch(body)) {
      out.writeln('${match![1]}$body');
    } else {
      final event = body == null ? null : _eventLabels.entries.where((e) => body.startsWith(e.key)).firstOrNull;
      if (event == null) {
        skipped++;
      } else {
        out.writeln('${match![1]}${event.value}');
      }
    }
  }
  if (skipped > 0) out.writeln('[diagnostics] Omitted $skipped lines outside the runtime event allowlist.');
  return out.toString();
}
