import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../feel/feel.dart';
import '../../../l10n/l10n.dart';
import '../../../state/settings/appearance_state.dart';
import '../../../state/content/artifacts.dart' show filesChannelProvider;

import '../../../themes/theme_library.dart';
import '../../common/app_sheet.dart';
import '../../common/brief_notice.dart';
import '../../common/list_page_row.dart';
import '../../theme/app_icons.dart';
import '../../theme/theme.dart';
import './theme_import_problem.dart';
import './theme_studio_sheet.dart';
export './theme_studio_sheet.dart' show ThemeStudioSheet;

// The theme pack list in appearance settings: pick, import and export packs, and the way into the Theme Studio
// (theme_studio_sheet.dart).

final themePackPickerProvider = Provider<Future<File?> Function()>(
  (ref) => () async {
    final picked = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: const ['zip']);
    if (picked == null) return null;
    final temp = File(
      '${(await getTemporaryDirectory()).path}/theme-import-${DateTime.now().microsecondsSinceEpoch}.zip',
    );
    final sink = temp.openWrite();
    try {
      await sink.addStream(picked.readAsByteStream());
    } finally {
      await sink.close();
    }
    return temp;
  },
);

class ThemePacksSection extends ConsumerStatefulWidget {
  const ThemePacksSection({super.key});

  @override
  ConsumerState<ThemePacksSection> createState() => _ThemePacksSectionState();
}

class _ThemePacksSectionState extends ConsumerState<ThemePacksSection> {
  bool _busy = false;

  Future<void> _selectPack(String? id) async {
    await ThemeRevealHost.run(context, () => ref.read(appearanceProvider.notifier).selectThemePack(id));
  }

  Future<void> _importZip() async {
    if (_busy) return;
    File? zip;
    setState(() => _busy = true);
    try {
      zip = await ref.read(themePackPickerProvider)();
      if (zip == null || !mounted) return;
      final (:id, :replaced) = await ref.read(themeLibraryProvider).install(zip, replaceExisting: true);
      ref.invalidate(userThemesProvider);
      ref.invalidate(themePackByIdProvider(id));
      ref.invalidate(themeLoadedFontsProvider(id));
      if (!mounted) return;
      await _selectPack(id);
      if (!mounted) return;
      showBriefNotice(
        context,
        replaced ? context.l10n.themePackUpdated : context.l10n.themePackImported,
      );
    } on ThemeImportException catch (error) {
      if (mounted) {
        showBriefNotice(context, themeImportProblemText(error, context.l10n));
      }
    } on Object {
      if (mounted) {
        showBriefNotice(context, context.l10n.themePackImportFailed);
      }
    } finally {
      if (zip != null) {
        unawaited(zip.delete().then((_) {}, onError: (_) {}));
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportZip(ThemePack pack) async {
    if (_busy) return;
    setState(() => _busy = true);
    Directory? tempDir;
    try {
      final root = await getTemporaryDirectory();
      tempDir = await root.createTemp('dsh-theme-export-');
      final fileName = '${pack.publicId}.zip';
      final dest = File('${tempDir.path}/$fileName');
      await ref.read(themeLibraryProvider).exportZip(pack.id, dest, publicId: pack.publicId);
      final where = await ref
          .read(filesChannelProvider)
          .saveToDownloads(dest.path, name: fileName, mime: 'application/zip');
      if (!mounted) return;
      showBriefNotice(context, context.l10n.themePackExported(fileName, where));
    } on ThemeImportException catch (error) {
      if (mounted) {
        showBriefNotice(context, themeImportProblemText(error, context.l10n));
      }
    } on Object {
      if (mounted) {
        showBriefNotice(context, context.l10n.themePackExportFailed);
      }
    } finally {
      if (tempDir != null) {
        unawaited(tempDir.delete(recursive: true).then((_) {}, onError: (_) {}));
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _removePack(ThemePack pack) async {
    final activeId = ref.read(appearanceProvider).themePackId;
    await ref.read(themeLibraryProvider).remove(pack.id);
    ref.invalidate(userThemesProvider);
    ref.invalidate(themePackByIdProvider(pack.id));
    ref.invalidate(themeLoadedFontsProvider(pack.id));
    if (activeId == pack.id) {
      await ref.read(appearanceProvider.notifier).selectThemePack(null);
    }
    if (!mounted) return;
    showBriefNotice(context, context.l10n.themePackRemoved(pack.displayName(context.l10n.localeName)));
  }

  Future<void> _openStudio([ThemePack? initial, bool editing = false]) async {
    final existing = ref.read(userThemesProvider).value ?? const <ThemePack>[];
    final existingIds = {for (final t in existing) t.publicId};
    final saved = await showAppSheet<ThemePack>(
      context,
      isScrollControlled: true,
      builder: (_) => ThemeStudioSheet(initial: initial, editing: editing, existingIds: existingIds),
    );
    if (saved == null || !mounted) return;
    ref.invalidate(userThemesProvider);
    ref.invalidate(themePackByIdProvider(saved.id));
    ref.invalidate(themeLoadedFontsProvider(saved.id));
    await _selectPack(saved.id);
    if (!mounted) return;
    showBriefNotice(
      context,
      context.l10n.themePackApplied(saved.displayName(context.l10n.localeName)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.l10n.localeName;
    final activeId = ref.watch(appearanceProvider.select((s) => s.themePackId));
    final userThemes = ref.watch(userThemesProvider).value ?? const <ThemePack>[];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListPageRow(
          key: const ValueKey('theme-pack-default'),
          icon: AppIcons.theme,
          title: context.l10n.commonDefault,
          trailing: activeId == null
              ? Icon(AppIcons.selected, size: 18, color: Theme.of(context).colorScheme.primary)
              : null,
          onTap: () => unawaited(_selectPack(null)),
        ),
        for (final pack in ThemePack.builtIns) ...[
          const SizedBox(height: 2),
          _ThemePackRow(
            key: ValueKey('theme-pack-${pack.id}'),
            pack: pack,
            languageCode: lang,
            selected: activeId == pack.id,
            onTap: () => unawaited(_selectPack(pack.id)),
            onCustomize: () => unawaited(_openStudio(pack)),
            onExport: () => unawaited(_exportZip(pack)),
          ),
        ],
        for (final pack in userThemes) ...[
          const SizedBox(height: 2),
          _ThemePackRow(
            key: ValueKey('theme-pack-${pack.id}'),
            pack: pack,
            languageCode: lang,
            selected: activeId == pack.id,
            onTap: () => unawaited(_selectPack(pack.id)),
            onCustomize: () => unawaited(_openStudio(pack, true)),
            onExport: () => unawaited(_exportZip(pack)),
            onDelete: () => unawaited(_removePack(pack)),
          ),
        ],
        const SizedBox(height: 2),
        ListPageRow(
          key: const ValueKey('theme-pack-studio'),
          icon: AppIcons.color,
          title: context.l10n.themePackCreate,
          subtitle: context.l10n.themePackCreateHint,
          chevron: true,
          onTap: () => unawaited(_openStudio(ref.read(activeThemePackProvider))),
        ),
        const SizedBox(height: 2),
        ListPageRow(
          key: const ValueKey('theme-pack-import'),
          icon: AppIcons.download,
          title: context.l10n.themePackImport,
          subtitle: context.l10n.themePackImportHint,
          onTap: _busy ? null : () => unawaited(_importZip()),
        ),
      ],
    );
  }
}

enum _PackMenuAction { customize, exportZip, delete }

class _ThemePackRow extends StatelessWidget {
  const _ThemePackRow({
    super.key,
    required this.pack,
    required this.languageCode,
    required this.selected,
    required this.onTap,
    required this.onCustomize,
    required this.onExport,
    this.onDelete,
  });

  final ThemePack pack;
  final String languageCode;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onCustomize;
  final VoidCallback onExport;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final dark = brightness == Brightness.dark;
    final accent = AppAccent.fromThemePack(pack);
    final seed = accent.seedFor(brightness);
    final neutrals = NeutralTones.forAccent(accent);
    final tokens = dark ? pack.palette.dark : pack.palette.light;
    final top = tokens.backdropTop != null ? Color(tokens.backdropTop!) : (dark ? neutrals.nightTop : neutrals.mistTop);
    final bottom = tokens.backdropBottom != null
        ? Color(tokens.backdropBottom!)
        : (dark ? neutrals.nightBottom : neutrals.mistBottom);
    final bubble = tokens.userBubble != null ? Color(tokens.userBubble!) : (dark ? accent.bubbleDark : accent.bubble);
    final bgGradient = switch (pack.surfaces.backdropGradient) {
      ThemeBackdropGradient.vertical => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [top, bottom],
      ),
      ThemeBackdropGradient.diagonal => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [top, bottom],
      ),
      ThemeBackdropGradient.horizontal => LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [top, bottom],
      ),
      ThemeBackdropGradient.radial => RadialGradient(
        center: const Alignment(0, -0.3),
        radius: 1.1,
        colors: [top, bottom],
      ),
    };
    final subtitle = pack.description.isNotEmpty
        ? pack.description
        : [
            pack.surfaces.preset.name,
            if (pack.typography.readingFont != 'system') pack.typography.readingFont,
            ...pack.tags,
          ].join(context.l10n.themePackListSeparator);

    return ListPageRow(
      leading: SizedBox(
        width: 30,
        height: 30,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            gradient: bgGradient,
            shape: RoundedRectangleBorder(
              borderRadius: const BorderRadius.all(Radius.circular(9)),
              side: BorderSide(
                color: selected ? seed : seed.withValues(alpha: dark ? 0.55 : 0.4),
                width: selected ? 1.8 : 1.0,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(4.5),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Container(
                    width: 13,
                    height: 6,
                    decoration: BoxDecoration(
                      color: bubble,
                      borderRadius: const BorderRadius.all(Radius.circular(3)),
                      border: Border.all(color: seed.withValues(alpha: 0.3), width: 0.5),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(color: seed, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Container(
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: (dark ? Colors.white : Colors.black).withValues(alpha: 0.22),
                          borderRadius: const BorderRadius.all(Radius.circular(2)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      title: pack.displayName(languageCode),
      subtitle: subtitle,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (selected)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Icon(AppIcons.selected, size: 18, color: scheme.primary),
            ),
          PopupMenuButton<_PackMenuAction>(
            icon: Icon(AppIcons.more, size: 18, color: scheme.onSurfaceVariant),
            tooltip: context.l10n.themePackMoreActions,
            onSelected: (action) {
              Feel.tick();
              return switch (action) {
                _PackMenuAction.customize => onCustomize(),
                _PackMenuAction.exportZip => onExport(),
                _PackMenuAction.delete => onDelete?.call(),
              };
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: _PackMenuAction.customize, child: Text(context.l10n.themePackCustomize)),
              PopupMenuItem(value: _PackMenuAction.exportZip, child: Text(context.l10n.themePackExport)),
              if (onDelete != null)
                PopupMenuItem(
                  value: _PackMenuAction.delete,
                  child: Text(context.l10n.themePackRemove, style: TextStyle(color: scheme.error)),
                ),
            ],
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}
