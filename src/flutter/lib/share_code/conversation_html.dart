import '../state/account/app_info.dart' show AppInfo;
import '../update/update_config.dart' show githubReleasesPage;
import './replay_viewer.dart';

/// MIME type of the exported page.
const conversationHtmlMime = 'text/html';

/// The self-contained page for a conversation file's text ([fileText], what
/// `encodeConversationFile` wrote).
String conversationHtml(String fileText, {required String title}) {
  // JSON inside <script>: no `<` may end the block early (`\u003c` is the
  // same character to JSON.parse).
  final data = fileText
      .trim()
      .replaceAll('<', r'\u003c')
      .replaceAll('>', r'\u003e')
      .replaceAll('&', r'\u0026')
      .replaceAll('\u2028', r'\u2028')
      .replaceAll('\u2029', r'\u2029');
  return replayViewerPage.replaceAllMapped(
    RegExp('__DSHGO_(TITLE|DATA|RELEASES)__'),
    (match) => switch (match[1]) {
      'TITLE' => '${_escape(title)}，${AppInfo.name}',
      'RELEASES' => _escape(githubReleasesPage.toString()),
      _ => data,
    },
  );
}

String _escape(String text) =>
    text.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');
