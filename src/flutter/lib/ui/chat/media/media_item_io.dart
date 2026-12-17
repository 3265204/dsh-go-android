import 'package:dsh_client/dsh_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../feel/feel.dart';
import '../../../l10n/l10n.dart';
import '../../../media/gallery.dart';
import '../../../state/content/artifact_files.dart';
import '../../../state/content/artifacts.dart';
import '../../common/brief_notice.dart';
import '../render/markdown_image.dart';
import '../widgets/image_actions.dart';

/// The original bytes of [item] (a picture), read where the host keeps it.
Future<Uint8List> mediaItemBytes(
  WidgetRef ref,
  String sessionId,
  MediaItem item, {
  WorkspaceImageReader? reader,
}) async {
  final image = await (reader ?? ref.read<CachedImageReader>(workspaceImageReaderProvider)).read(sessionId, item.path);
  return switch (image) {
    RasterImage(:final provider) => imageProviderBytes(provider),
    SvgImageBytes(:final bytes) => bytes,
  };
}

/// 「保存到相册」 for a batch: one says 「已保存到相册」 as usual; several say
/// how many. Videos stream from local materialized files into the gallery.
Future<void> saveMediaItems(BuildContext context, WidgetRef ref, String sessionId, List<MediaItem> items) async {
  final pictures = items.where((i) => !i.isVideo).toList();
  final videos = items.where((i) => i.isVideo).toList();
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l10n = context.l10n;
  if (pictures.length == 1 && videos.isEmpty) {
    await saveImageToGallery(
      context,
      () => mediaItemBytes(ref, sessionId, pictures.single),
      name: pictures.single.name,
    );
    return;
  }
  final media = ref.read(mediaChannelProvider);
  final files = ref.read(artifactFilesProvider);
  var saved = 0;
  var backedOut = false;
  String? failure;
  for (final item in pictures) {
    try {
      await saveToGallery(media, await mediaItemBytes(ref, sessionId, item), name: item.name);
      saved++;
    } on GallerySaveException catch (e) {
      // Backed out of the system's window: stop asking, and nothing to report for it.
      backedOut = e.code == 'cancelled';
      if (backedOut) break;
      failure ??= e.code;
    } catch (_) {
      failure ??= 'failed';
    }
  }
  for (final item in videos) {
    if (backedOut) break;
    try {
      final file = await files.materialize(
        sessionId,
        Artifact(path: item.path, origin: ArtifactOrigin.linked, turn: 0),
      );
      await media.saveVideoFile(file.path, name: item.name);
      saved++;
    } on PlatformException catch (error) {
      // Backed out of HarmonyOS's album window: stop asking, nothing to report.
      if (saveWindowDismissed(error)) break;
      failure ??= error.code;
    } catch (_) {
      failure ??= 'failed';
    }
  }
  if (saved > 0) {
    Feel.tap();
    messenger?.showBriefNotice(videos.isEmpty ? l10n.mediaSavedCount(saved) : l10n.mediaSavedFilesCount(saved));
  }
  if (failure != null) {
    messenger?.showSnackBar(SnackBar(content: Text(gallerySaveErrorText(failure))));
  }
}

/// 「分享」 a batch: the share sheet with every file of it, as stored.
Future<void> shareMediaItems(BuildContext context, WidgetRef ref, String sessionId, List<MediaItem> items) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    final files = <XFile>[];
    final names = <String>[];
    for (final item in items) {
      if (item.isVideo) {
        final file = await ref
            .read(artifactFilesProvider)
            .materialize(sessionId, Artifact(path: item.path, origin: ArtifactOrigin.linked, turn: 0));
        files.add(XFile(file.path, mimeType: item.mime, name: item.name));
        names.add(item.name);
        continue;
      }
      final image = await galleryImage(await mediaItemBytes(ref, sessionId, item));
      final name = galleryFileName(item.name, image.mime);
      files.add(XFile.fromData(image.bytes, mimeType: image.mime, name: name));
      names.add(name);
    }
    if (files.isEmpty) return;
    await SharePlus.instance.share(ShareParams(files: files, fileNameOverrides: names));
  } catch (_) {
    messenger?.showSnackBar(SnackBar(content: Text(l10n.chatShareFailed)));
  }
}

/// 「在其他应用中打开」: a video until the app plays them itself.
Future<void> openMediaElsewhere(BuildContext context, WidgetRef ref, String sessionId, MediaItem item) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    await ref
        .read(artifactFilesProvider)
        .open(sessionId, Artifact(path: item.path, origin: ArtifactOrigin.linked, turn: 0), chooser: true);
  } catch (e) {
    messenger?.showSnackBar(SnackBar(content: Text(artifactErrorText(e))));
  }
}
