import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../state/account/app_info.dart';
import '../common/capsule_chip.dart';
import '../common/list_page_row.dart';
import '../onboarding/onboarding_button.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import './phone_widgets.dart';

/// ROM families with their own way to "允许受限制的设置".
enum RomFamily {
  vivo,
  xiaomi,
  oppo,
  honor,
  huawei,
  stock;

  String get label => switch (this) {
    RomFamily.vivo => 'vivo / iQOO',
    RomFamily.xiaomi => appL10n.brandXiaomi,
    RomFamily.oppo => appL10n.brandOppo,
    RomFamily.honor => appL10n.brandHonor,
    RomFamily.huawei => appL10n.brandHuawei,
    RomFamily.stock => appL10n.phoneRomStock,
  };

  /// From `Build.MANUFACTURER` (or brand); unknown → [stock].
  static RomFamily of(String? manufacturer) {
    final m = (manufacturer ?? '').toLowerCase();
    if (m.contains('vivo') || m.contains('iqoo')) return vivo;
    if (m.contains('xiaomi') || m.contains('redmi') || m.contains('poco')) {
      return xiaomi;
    }
    if (m.contains('oppo') || m.contains('oneplus') || m.contains('realme')) {
      return oppo;
    }
    if (m.contains('honor')) return honor;
    if (m.contains('huawei')) return huawei;
    return stock;
  }
}

/// Where the option sits on the App info page, for the drawn diagram.
enum GuideSpot { overflowMenu, advancedSection }

class RomGuide {
  const RomGuide({required this.steps, this.spot, this.note, this.noteTone = NoteTone.info});

  final List<String> steps;
  final GuideSpot? spot;
  final String? note;
  final NoteTone noteTone;

  static RomGuide of(RomFamily rom) {
    final tryOnce = appL10n.phoneRestrictedTryAccessibility;
    final back = appL10n.phoneRestrictedBackAccessibility;
    final menuSteps = [tryOnce, appL10n.phoneRestrictedOpenInfoStep, appL10n.phoneRestrictedMenuStep, back];
    return switch (rom) {
      RomFamily.stock || RomFamily.honor => RomGuide(steps: menuSteps, spot: GuideSpot.overflowMenu),
      RomFamily.vivo => RomGuide(steps: menuSteps, spot: GuideSpot.overflowMenu, note: appL10n.phoneRestrictedVivoNote),
      RomFamily.xiaomi => RomGuide(
        steps: [tryOnce, appL10n.phoneRestrictedOpenInfoStep, appL10n.phoneRestrictedAdvancedStep, back],
        spot: GuideSpot.advancedSection,
      ),
      RomFamily.oppo => RomGuide(
        steps: menuSteps,
        spot: GuideSpot.overflowMenu,
        note: appL10n.phoneRestrictedOppoNote,
        noteTone: NoteTone.warn,
      ),
      RomFamily.huawei => RomGuide(
        steps: [appL10n.phoneRestrictedHuaweiAccessibility, appL10n.phoneRestrictedHuaweiNote],
      ),
    };
  }
}

enum RestrictedDestination { appInfo, accessibility }

/// All entry points use the same illustration and actions. The permission
/// walk owns consent, opening Settings and re-reading the service on return.
class RestrictedSettingsGuide extends StatefulWidget {
  const RestrictedSettingsGuide({
    super.key,
    required this.rom,
    required this.suggestAppInfo,
    required this.onOpen,
    this.inlineActions = true,
  });

  final RomFamily rom;
  final bool suggestAppInfo;
  final ValueChanged<RestrictedDestination>? onOpen;
  final bool inlineActions;

  /// The first-run walk pins these actions outside the scrolling illustration.
  Widget action(BuildContext context, {required bool primary}) {
    final info = primary == suggestAppInfo;
    final destination = info ? RestrictedDestination.appInfo : RestrictedDestination.accessibility;
    return onboardingButton(
      key: ValueKey(primary ? 'access-primary' : 'access-restricted-alternate'),
      label: info ? context.l10n.phoneRestrictedOpenInfo : context.l10n.phoneRestrictedOpenAccessibility,
      onPressed: onOpen == null ? null : () => onOpen?.call(destination),
      outlined: !primary,
    );
  }

  @override
  State<RestrictedSettingsGuide> createState() => _RestrictedSettingsGuideState();
}

class _RestrictedSettingsGuideState extends State<RestrictedSettingsGuide> {
  RomFamily? _picked;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final rom = _picked ?? widget.rom;
    final guide = RomGuide.of(rom);
    final info = widget.action(context, primary: widget.suggestAppInfo);
    final accessibility = widget.action(context, primary: !widget.suggestAppInfo);
    final stacked = MediaQuery.textScalerOf(context).scale(16) > 20 || MediaQuery.sizeOf(context).width < 360;
    final steps = ListPageCard(
      margin: EdgeInsets.zero,
      title: l10n.phoneRestrictedSteps,
      children: [NumberedSteps(guide.steps)],
    );
    final diagram = guide.spot == null
        ? null
        : ListPageCard(
            margin: EdgeInsets.zero,
            title: l10n.phoneRestrictedDiagram,
            children: [GuideDiagram(advanced: guide.spot == GuideSpot.advancedSection)],
          );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(l10n.phoneRestrictedTitle, style: theme.textTheme.titleMedium)),
        const SizedBox(height: 6),
        Text(l10n.phoneRestrictedSubtitle(l10n.phoneRestrictedAccessibility), style: theme.textTheme.bodyMedium),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final family in RomFamily.values)
              CapsuleChoiceChip(
                label: family.label,
                selected: family == rom,
                onSelected: () => setState(() => _picked = family),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: diagram == null
              ? steps
              : LayoutBuilder(
                  builder: (context, constraints) => constraints.maxWidth >= 620
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: steps),
                            const SizedBox(width: 12),
                            Expanded(child: diagram),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [steps, const SizedBox(height: 12), diagram],
                        ),
                ),
        ),
        if (guide.note case final note?)
          PhoneNote(text: note, tone: guide.noteTone, margin: const EdgeInsets.only(bottom: 12)),
        if (widget.inlineActions) ...[
          if (stacked) ...[
            info,
            const SizedBox(height: 8),
            accessibility,
          ] else
            Row(
              children: [
                Expanded(child: info),
                const SizedBox(width: 12),
                Expanded(child: accessibility),
              ],
            ),
          const SizedBox(height: 12),
        ],
        Text(
          l10n.phoneRestrictedFootnote,
          style: theme.textTheme.bodySmall?.copyWith(color: DshColors.of(context).textTertiary),
        ),
      ],
    );
    // The scroll view moves the whole guide; keep its chips, steps and
    // illustration in one layer until the selection or content changes.
    return RepaintBoundary(child: content);
  }
}

/// Two sketched phone screens: App info → the option. Drawn with widgets so it
/// follows the theme and never goes stale like a screenshot would.
class GuideDiagram extends StatelessWidget {
  const GuideDiagram({super.key, this.advanced = false});

  /// Xiaomi-style: the option sits under 「高级设置」 instead of the ⋮ menu.
  final bool advanced;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    Widget caption(String text) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: theme.textTheme.labelMedium?.copyWith(color: muted),
      ),
    );

    final first = advanced
        ? _MiniPhone(
            title: l10n.phoneRestrictedAppInfo,
            children: [
              const _MiniApp(),
              _MiniRow(l10n.phoneRestrictedPermissionsManager),
              _MiniRow(l10n.phoneRestrictedBatterySaver),
              _MiniRow(l10n.phoneRestrictedAdvanced, highlight: true, chevron: true),
            ],
          )
        : _MiniPhone(
            title: l10n.phoneRestrictedAppInfo,
            menuHighlight: true,
            children: [
              const _MiniApp(),
              _MiniRow(l10n.phoneControlNotifications),
              _MiniRow(l10n.phoneRestrictedPermissions),
              _MiniRow(l10n.phoneRestrictedBattery),
            ],
          );
    final second = advanced
        ? _MiniPhone(
            title: l10n.phoneRestrictedAdvanced,
            children: [
              const _MiniRow.placeholder(),
              _MiniRow(l10n.phoneRestrictedTitle, highlight: true, toggle: true),
              const _MiniRow.placeholder(),
            ],
          )
        : _MiniPhone(
            title: l10n.phoneRestrictedAppInfo,
            dimmed: true,
            popup: [null, l10n.phoneRestrictedTitle],
            children: [
              const _MiniApp(),
              _MiniRow(l10n.phoneControlNotifications),
              _MiniRow(l10n.phoneRestrictedPermissions),
              _MiniRow(l10n.phoneRestrictedBattery),
            ],
          );

    return Semantics(
      label: advanced ? l10n.phoneRestrictedDiagramAdvanced : l10n.phoneRestrictedDiagramMenu,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: [
                    first,
                    caption(advanced ? l10n.phoneRestrictedCaptionAdvanced : l10n.phoneRestrictedCaptionMenu),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 100),
                child: Icon(AppIcons.forward, size: 20, color: muted),
              ),
              Expanded(
                child: Column(
                  children: [
                    second,
                    caption(advanced ? l10n.phoneRestrictedCaptionToggle : l10n.phoneRestrictedCaptionOption),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniPhone extends StatelessWidget {
  const _MiniPhone({
    required this.title,
    required this.children,
    this.menuHighlight = false,
    this.dimmed = false,
    this.popup,
  });

  final String title;
  final List<Widget> children;
  final bool menuHighlight;

  /// The page under an open popup menu.
  final bool dimmed;

  /// Popup menu items (null: an unlabeled placeholder); the last one is the target.
  final List<String?>? popup;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final small = theme.textTheme.labelSmall!.copyWith(fontSize: 10, height: 1.3);
    final page = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Status bar.
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 2),
          child: Row(
            children: [
              _Bar(width: 14, color: scheme.outlineVariant),
              const Spacer(),
              _Bar(width: 20, color: scheme.outlineVariant),
            ],
          ),
        ),
        // App bar.
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 2, 4, 4),
          child: Row(
            children: [
              Icon(AppIcons.back, size: 13, color: scheme.onSurfaceVariant),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: small.copyWith(fontWeight: FontWeight.w600, color: scheme.onSurface),
                ),
              ),
              _Ring(
                on: menuHighlight,
                circle: true,
                child: Icon(
                  AppIcons.moreVertical,
                  size: 14,
                  color: menuHighlight ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        ...children,
        const SizedBox(height: 8),
      ],
    );
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppShape.radiusLg,
          side: BorderSide(color: scheme.outlineVariant, width: 1.5),
        ),
      ),
      child: ClipRRect(
        borderRadius: AppShape.radiusLg,
        child: Stack(
          children: [
            // A phone-shaped minimum; larger system fonts can grow the sketch.
            const AspectRatio(aspectRatio: 0.6),
            Opacity(opacity: dimmed ? 0.35 : 1, child: page),
            if (popup case final items?)
              Positioned(
                top: 22,
                right: 4,
                left: 14,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: scheme.surfaceContainerHighest,
                    shadows: const [BoxShadow(blurRadius: 8, color: Color(0x33000000), offset: Offset(0, 2))],
                    shape: const RoundedRectangleBorder(borderRadius: AppShape.radiusSm),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, item) in items.indexed)
                          item == null
                              ? const _MiniRow.placeholder(dense: true)
                              : _MiniRow(item, highlight: i == items.length - 1, dense: true),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MiniApp extends StatelessWidget {
  const _MiniApp();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      child: Column(
        children: [
          DecoratedBox(
            decoration: ShapeDecoration(color: scheme.primary, shape: const CircleBorder()),
            child: const SizedBox.square(dimension: 22),
          ),
          const SizedBox(height: 3),
          Text(AppInfo.name, style: theme.textTheme.labelSmall?.copyWith(fontSize: 10, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _MiniRow extends StatelessWidget {
  const _MiniRow(this.label, {this.highlight = false, this.chevron = false, this.toggle = false, this.dense = false});

  /// A row whose label doesn't matter: drawn as a bar, so the sketch never
  /// claims a menu item a given ROM may not have.
  const _MiniRow.placeholder({this.dense = false}) : label = null, highlight = false, chevron = false, toggle = false;

  final String? label;
  final bool highlight;
  final bool chevron;
  final bool toggle;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final label = this.label;
    if (label == null) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 10, vertical: dense ? 6 : 8),
        child: Align(
          alignment: Alignment.centerLeft,
          child: _Bar(width: dense ? 48 : 56, color: scheme.outlineVariant),
        ),
      );
    }
    final color = highlight ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;
    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.labelSmall?.copyWith(
        fontSize: 10,
        height: 1.3,
        color: color,
        fontWeight: highlight ? FontWeight.w600 : null,
      ),
    );
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: dense ? 3 : 5, vertical: dense ? 1 : 2),
      child: _Ring(
        on: highlight,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 5, vertical: dense ? 4 : 5),
          child: Row(
            children: [
              Expanded(child: text),
              if (chevron) Icon(AppIcons.disclosure, size: 12, color: color),
              if (toggle)
                DecoratedBox(
                  decoration: ShapeDecoration(
                    color: highlight ? scheme.primary : scheme.outlineVariant,
                    shape: const StadiumBorder(),
                  ),
                  child: SizedBox(
                    width: 18,
                    height: 10,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.all(1.5),
                        child: DecoratedBox(
                          decoration: ShapeDecoration(color: scheme.onPrimary, shape: const CircleBorder()),
                          child: const SizedBox.square(dimension: 7),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The highlight: accent ring + tint around the thing to tap.
class _Ring extends StatelessWidget {
  const _Ring({required this.on, required this.child, this.circle = false});

  final bool on;
  final bool circle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (!on) {
      return circle ? Padding(padding: const EdgeInsets.all(3), child: child) : child;
    }
    final side = BorderSide(color: scheme.primary, width: 1.5);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: scheme.primaryContainer,
        shape: circle ? CircleBorder(side: side) : RoundedRectangleBorder(borderRadius: AppShape.radiusXs, side: side),
      ),
      child: circle ? Padding(padding: const EdgeInsets.all(3), child: child) : child,
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.width, required this.color});

  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(color: color, shape: const StadiumBorder()),
    child: SizedBox(width: width, height: 4),
  );
}
