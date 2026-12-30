import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../feel/feel.dart';
import '../../l10n/l10n.dart';

import '../../state/misc/visit_days_state.dart';
import '../common/app_sheet.dart';
import '../common/pressable.dart';
import '../common/sheet_title_bar.dart';
import '../common/sliding_number.dart';
import '../common/smooth_size.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';

import './brand_mark.dart';
import './talk_heatmap.dart';

// The first visit of the day highlights today and rolls the counts forward.
// The conversation heatmap below the calendar tracks a separate activity.

Future<void> showVisitCalendar(BuildContext context) =>
    showAppSheet<void>(context, isScrollControlled: true, builder: (_) => const VisitCalendar());

/// Today's milestone, once the visit is recorded: the first day ever,
/// or a streak worth marking.
String? visitMilestone(L10n l10n, VisitDays visits, int today) {
  if (visits.lit != today) return null;
  if (visits.days.length == 1) return l10n.visitMilestoneFirst;
  return switch (visits.streakTo(today)) {
    3 => l10n.visitMilestone3,
    7 => l10n.visitMilestone7,
    14 => l10n.visitMilestone14,
    30 => l10n.visitMilestone30,
    100 => l10n.visitMilestone100,
    365 => l10n.visitMilestone365,
    _ => null,
  };
}

class VisitCalendar extends ConsumerStatefulWidget {
  const VisitCalendar({super.key});

  @override
  ConsumerState<VisitCalendar> createState() => _VisitCalendarState();
}

class _VisitCalendarState extends ConsumerState<VisitCalendar> with SingleTickerProviderStateMixin {
  /// Today's highlight.
  late final _light = AnimationController(vsync: this, duration: AppMotion.emphasized);
  late DateTime _month;
  Timer? _wait;

  /// The day the sheet has shown (lit, or is lighting): open across midnight,
  /// the new day lights up too.
  int? _day;

  @override
  void initState() {
    super.initState();
    final now = ref.read(visitClockProvider)();
    _month = DateTime(now.year, now.month);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Open across midnight: today still counts.
      unawaited(ref.read(visitDaysProvider.notifier).mark());
      ref.listenManual(visitDaysProvider, (_, visits) => _begin(visits), fireImmediately: true);
    });
  }

  void _begin(VisitDays visits) {
    final today = ref.read(visitDaysProvider.notifier).today;
    if (!visits.loaded || _day == today) return;
    _day = today;
    _wait?.cancel();
    if (visits.lit == today) {
      _light.value = 1;
      return;
    }
    _light.value = 0;
    // Once the sheet has risen.
    _wait = Timer(AppMotion.of(context, AppMotion.sheetIn), _lightUp);
  }

  void _lightUp() {
    if (!mounted) return;
    final days = ref.read(visitDaysProvider.notifier);
    unawaited(days.light());
    final marked = visitMilestone(context.l10n, ref.read(visitDaysProvider), days.today) != null;
    Feel.haptic(marked ? Haptic.success : Haptic.tap);
    if (AppMotion.reduced(context)) {
      _light.value = 1;
    } else {
      unawaited(_light.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _wait?.cancel();
    _light.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final visits = ref.watch(visitDaysProvider);
    final now = ref.watch(visitClockProvider)();
    final today = dayKey(now);
    // Until today is highlighted, the counts are yesterday's; they roll on with it.
    final pending = visits.lit != today && visits.days.contains(today) ? 1 : 0;
    final first = visits.first;
    final earliest = first == null ? _month : DateTime(first ~/ 10000, first ~/ 100 % 100);
    final latest = DateTime(now.year, now.month);
    void go(int by) {
      Feel.tick();
      setState(() => _month = DateTime(_month.year, _month.month + by));
    }

    final back = _month.isAfter(earliest);
    final on = _month.isBefore(latest);
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetTitleBar(l10n.visitCalendarTitle),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(SheetTitleBar.inset, 4, SheetTitleBar.inset, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Counts(
                    streak: visits.streakTo(today, withDay: pending == 0),
                    month: visits.inMonth(now.year, now.month) - pending,
                    total: visits.days.length - pending,
                  ),
                  _Milestone(visitMilestone(l10n, visits, today)),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          DateFormat.yMMMM(Localizations.localeOf(context).toLanguageTag()).format(_month),
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: scheme.onSurface),
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.visitMonthPrevious,
                        onPressed: back ? () => go(-1) : null,
                        icon: const Icon(AppIcons.pagePrevious, size: 18),
                      ),
                      IconButton(
                        tooltip: l10n.visitMonthNext,
                        onPressed: on ? () => go(1) : null,
                        icon: const Icon(AppIcons.pageNext, size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onHorizontalDragEnd: (details) {
                      final v = details.primaryVelocity ?? 0;
                      if (v > 300 && back) go(-1);
                      if (v < -300 && on) go(1);
                    },
                    child: SmoothSize(
                      duration: AppMotion.of(context, AppMotion.standard),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: AnimatedSwitcher(
                        duration: AppMotion.of(context, AppMotion.quick),
                        child: _Month(
                          key: ValueKey(_month),
                          month: _month,
                          visits: visits,
                          today: today,
                          light: _light,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const TalkHeatmap(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Counts extends StatelessWidget {
  const _Counts({required this.streak, required this.month, required this.total});

  final int streak;
  final int month;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final label = AppType.eyebrow(color: scheme.onSurfaceVariant);
    Widget count(int value, TextStyle style, double unit) => FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          SlidingNumber(value, style: style),
          SizedBox(width: unit * 0.3),
          Text(
            l10n.visitDaysUnit(value),
            style: TextStyle(fontSize: unit, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
    Widget small(String title, int value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(title, style: label),
          const SizedBox(height: 4),
          count(value, TextStyle(fontSize: 22, fontWeight: FontWeight.w500, color: scheme.onSurface), 12),
        ],
      ),
    );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.5,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.visitStreakLabel, style: label),
                const SizedBox(height: 6),
                count(streak, AppType.display(size: 52, color: scheme.onSurface), 15),
              ],
            ),
          ),
          small(l10n.visitThisMonth, month),
          const SizedBox(width: 12),
          small(l10n.visitInAll, total),
        ],
      ),
    );
  }
}

/// Today's line of its own: a small capsule that appears with the highlight.
class _Milestone extends StatelessWidget {
  const _Milestone(this.text);

  final String? text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = this.text;
    return SmoothSize(
      duration: AppMotion.of(context, AppMotion.emphasized),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topLeft,
      child: AnimatedSwitcher(
        duration: AppMotion.of(context, AppMotion.emphasized),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween(begin: 0.9, end: 1.0).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutBack)),
            alignment: Alignment.centerLeft,
            child: child,
          ),
        ),
        layoutBuilder: (current, previous) => Stack(alignment: Alignment.topLeft, children: [...previous, ?current]),
        child: text == null
            ? const SizedBox(width: double.infinity)
            : Padding(
                key: ValueKey(text),
                padding: const EdgeInsets.only(top: 14),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 7, 14, 7),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const BrandMark(size: 16),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(text, style: TextStyle(fontSize: 13, color: scheme.onSurface)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

enum _Day {
  /// Before the first day kept, or still to come: just the date.
  quiet,

  /// The app wasn't opened.
  missed,

  /// It was.
  came,

  /// Today: lit by [_Month.light].
  today,
}

class _Month extends StatelessWidget {
  const _Month({super.key, required this.month, required this.visits, required this.today, required this.light});

  final DateTime month;
  final VisitDays visits;
  final int today;
  final Animation<double> light;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final local = MaterialLocalizations.of(context);
    final start = local.firstDayOfWeekIndex;
    final lead = (DateTime(month.year, month.month).weekday % 7 - start) % 7;
    final count = DateTime(month.year, month.month + 1, 0).day;
    final rows = ((lead + count) / 7).ceil();
    final first = visits.first;
    final dateFormat = DateFormat.MMMd(Localizations.localeOf(context).toLanguageTag());
    return LayoutBuilder(
      builder: (context, box) {
        final cell = math.min(box.maxWidth / 7, 52.0);
        Widget at(int index) {
          final date = index - lead + 1;
          if (date < 1 || date > count) return SizedBox.square(dimension: cell);
          final key = dayKey(DateTime(month.year, month.month, date));
          final kind = key == today
              ? _Day.today
              : key > today || first == null || key < first
              ? _Day.quiet
              : visits.days.contains(key)
              ? _Day.came
              : _Day.missed;
          final day = dateFormat.format(DateTime(month.year, month.month, date));
          return _CalendarDay(
            date: date,
            kind: kind,
            size: cell,
            light: kind == _Day.today ? light : null,
            label: kind == _Day.came || kind == _Day.today ? l10n.visitDayCame(day) : day,
          );
        }

        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 7; i++)
                    SizedBox(
                      width: cell,
                      height: 24,
                      child: Center(
                        child: Text(
                          local.narrowWeekdays[(start + i) % 7],
                          style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                        ),
                      ),
                    ),
                ],
              ),
              for (var r = 0; r < rows; r++)
                Row(mainAxisSize: MainAxisSize.min, children: [for (var c = 0; c < 7; c++) at(r * 7 + c)]),
            ],
          ),
        );
      },
    );
  }
}

class _CalendarDay extends StatelessWidget {
  const _CalendarDay({required this.date, required this.kind, required this.size, required this.label, this.light});

  final int date;
  final _Day kind;
  final double size;
  final String label;
  final Animation<double>? light;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (fill, ink, weight) = switch (kind) {
      _Day.today => (colors.primary, colors.onPrimary, FontWeight.w700),
      _Day.came => (colors.primaryContainer, colors.onPrimaryContainer, FontWeight.w600),
      _Day.missed => (Colors.transparent, colors.onSurfaceVariant, FontWeight.w400),
      _Day.quiet => (Colors.transparent, colors.onSurface.withValues(alpha: 0.45), FontWeight.w400),
    };
    final visited = kind == _Day.today || kind == _Day.came;
    final diameter = math.min(36.0, size * 0.78);
    Widget mark = Container(
      width: diameter,
      height: diameter,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '$date',
          maxLines: 1,
          style: AppType.tabular(TextStyle(fontSize: 14, height: 1.1, fontWeight: weight, color: ink)),
        ),
      ),
    );
    if (light case final light?) {
      mark = ScaleTransition(
        scale: Tween(begin: 0.86, end: 1.0).chain(CurveTween(curve: Curves.easeOutCubic)).animate(light),
        child: mark,
      );
    }
    final cell = SizedBox.square(
      dimension: size,
      child: Center(child: mark),
    );
    if (!visited) return Semantics(label: label, excludeSemantics: true, child: cell);
    return Pressable(semanticLabel: label, onTap: Feel.tick, haptic: false, scale: 0.92, child: cell);
  }
}
