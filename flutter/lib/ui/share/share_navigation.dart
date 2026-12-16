import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../share_code/conversation_share.dart';
import '../../state/chat/chat_state.dart';
import '../../state/content/artifacts.dart';
import './share_content.dart';

/// How much of a conversation goes out.
enum ShareScope {
  /// The reply the panel was opened from, and the question above it.
  reply,

  /// Messages picked one by one (or a stretch at once).
  picked,

  /// All of it.
  whole;

  String get label => switch (this) {
    ShareScope.reply => appL10n.viewShareScopeReply,
    ShareScope.picked => appL10n.viewShareScopePicked,
    ShareScope.whole => appL10n.viewShareWhole,
  };
}

/// What a shared conversation carries besides its messages. Set once, true
/// for every way out. Redaction (keys, personal paths) is not a choice: it
/// always applies.
@immutable
class SharePrivacy {
  const SharePrivacy({this.thinking = true, this.tools = true, this.images = true});

  /// The reasoning behind replies (files and links; a card never shows it).
  final bool thinking;

  /// Tool calls with their results, todos and goals; on a card, what the
  /// agent did.
  final bool tools;

  /// Pictures attached to prompts; on a card, a reply's pictures too.
  final bool images;

  SharePrivacy copyWith({bool? thinking, bool? tools, bool? images}) =>
      SharePrivacy(thinking: thinking ?? this.thinking, tools: tools ?? this.tools, images: images ?? this.images);

  @override
  bool operator ==(Object other) =>
      other is SharePrivacy && other.thinking == thinking && other.tools == tools && other.images == images;

  @override
  int get hashCode => Object.hash(thinking, tools, images);
}

/// What the panel shares.
@immutable
sealed class ShareSubject {
  const ShareSubject();
}

/// A conversation: one in the chat ([sessionId]) or a replayed one
/// ([replay]). [reply] is the reply the panel was opened from (「这条回复」);
/// without it the panel starts at the whole conversation.
final class ConversationSubject extends ShareSubject {
  const ConversationSubject({this.sessionId, this.replay, this.reply}) : assert(sessionId != null || replay != null);

  final String? sessionId;
  final ReplaySource? replay;
  final AssistantChatItem? reply;
}

/// A replayed conversation as the replay page holds it.
@immutable
class ReplaySource {
  const ReplaySource({required this.share, required this.state, this.assets = const {}, this.container});

  final ConversationShare share;

  /// The conversation at the end of its replay, as the chat's items.
  final ChatState state;

  /// The file's pictures by asset id (= the replay's attachment id).
  final Map<String, ConversationAsset> assets;

  /// The replay page's providers (its pictures come from the file).
  final ProviderContainer? container;
}

/// A delivered file: its card ([card], [refine] once the picture or first
/// lines are in) and the file itself.
final class ArtifactSubject extends ShareSubject {
  const ArtifactSubject({required this.sessionId, required this.artifact, required this.card, this.refine});

  final String sessionId;
  final Artifact artifact;
  final ShareContent card;
  final Future<ShareContent?>? refine;
}

typedef SharePanelOpener = Future<void> Function(BuildContext, ShareSubject, {ShareScope? scope});

final sharePanelOpenerProvider = Provider<SharePanelOpener>((_) {
  throw StateError('Sharing must be wired at the app entry point.');
});
