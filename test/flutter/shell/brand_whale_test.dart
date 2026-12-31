import 'dart:ui' as ui;

import 'package:dsh_app/launch/custom_launch.dart';
import 'package:dsh_app/launch/launch_state.dart';
import 'package:dsh_app/performance/refresh_rate.dart';
import 'package:dsh_app/ui/chat/widgets/whale_indicator.dart';
import 'package:dsh_app/ui/launch/launch_overlay.dart';
import 'package:dsh_app/ui/launch/whale_painter.dart';
import 'package:dsh_app/ui/settings/appearance/app_icon_picker.dart';
import 'package:dsh_app/ui/shell/brand_glyph.g.dart';
import 'package:dsh_app/ui/shell/brand_mark.dart';
import 'package:dsh_app/ui/shell/whale_art.dart';
import 'package:dsh_app/state/settings/app_icon_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('both colourways use the archived colours even if launch and app brightness differ', () {
    for (final dark in [false, true]) {
      final scheme = dark
          ? const ColorScheme.light()
          : const ColorScheme.dark();
      final splash = WhaleColours.from(scheme, dark: dark);
      final launcher = AppIconArt.of(
        AppIcon.mist,
        systemBrightness: dark ? Brightness.dark : Brightness.light,
      );
      expect(launcher.mark, Color(dark ? 0xFFD6E3FF : 0xFF4D6BFE));
      expect(launcher.background, Color(dark ? 0xFF1A1B20 : 0xFFFFFFFF));
      expect(splash.mark, launcher.mark);
      expect(splash.container, launcher.background);
      expect(splash.wordmark, dark ? LaunchColors.paper : LaunchColors.ink);
    }
  });

  test('manually selected launcher colours stay fixed across system theme changes', () {
    for (final icon in [AppIcon.ink, AppIcon.night, AppIcon.frost]) {
      final light = AppIconArt.of(icon, systemBrightness: Brightness.light);
      final dark = AppIconArt.of(icon, systemBrightness: Brightness.dark);
      expect(light.background, dark.background);
      expect(light.mark, dark.mark);
    }
  });

  test('all strokes and droplets fit the round adaptive icon safe zone', () {
    void check(Offset point, double radius) {
      final extent = (point - BrandGlyph.launcherCenter).distance + radius;
      expect(extent * BrandGlyph.launcherScale, lessThanOrEqualTo(33));
    }

    for (final (path, width) in [
      (BrandGlyph.ventral, BrandGlyph.ventralWidth),
      (BrandGlyph.fluke, BrandGlyph.flukeWidth),
      (BrandGlyph.dorsal, BrandGlyph.dorsalWidth),
      (BrandGlyph.spout, BrandGlyph.spoutWidth),
    ]) {
      final metric = path.computeMetrics().single;
      for (var i = 0; i <= 100; ++i) {
        check(
          metric.getTangentForOffset(metric.length * i / 100)!.position,
          width / 2,
        );
      }
    }
    for (final dot in [BrandGlyph.drop, BrandGlyph.mist, BrandGlyph.eye]) {
      check(dot.center, dot.radius);
    }
    expect(
      BrandMark.aspect,
      closeTo(BrandGlyph.box.width / BrandGlyph.box.height, 0.00001),
    );
  });

  test('launcher leaves even horizontal margins and room for the spray', () {
    final bounds = BrandGlyph.box;
    final center = BrandGlyph.launcherCenter;
    final width = bounds.width * BrandGlyph.launcherScale;
    expect(width / BrandGlyph.tileSide, closeTo(0.68, 0.01));
    expect((center.dx - bounds.center.dx).abs(), lessThan(1));
    expect(center.dy - bounds.center.dy, inInclusiveRange(1, 3));
    expect((center.dy - bounds.top) * BrandGlyph.launcherScale, lessThan(24));
  });

  test('flexing the tail keeps both tips attached', () {
    for (final flick in [-5.5, 0.0, 5.5]) {
      final fin = BrandGlyph.flukeAt(flick).computeMetrics().single;
      final belly = BrandGlyph.ventralAt(flick).computeMetrics().single;
      final back = BrandGlyph.dorsalAt(flick).computeMetrics().single;
      Offset end(ui.PathMetric m) => m.getTangentForOffset(m.length)!.position;
      expect(
        (end(belly) - fin.getTangentForOffset(0)!.position).distance,
        lessThan(0.001),
      );
      expect((end(back) - end(fin)).distance, lessThan(0.001));
    }
  });

  testWidgets(
    'reduced motion without a native icon shows the final frame without waiting',
    (tester) async {
      final controller = LaunchController(
        snapshot: const LaunchSnapshot(
          sdk: 35,
          systemSplash: false,
          systemIcon: false,
          iconPx: 160,
          background: LaunchColors.nightTop,
          backgroundBottom: LaunchColors.nightBottom,
          dark: true,
        ),
        native: false,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: LaunchOverlay(controller: controller, reduceMotion: true),
        ),
      );
      await tester.pump();
      final view = tester.widget<CustomPaint>(
        find.byKey(LaunchOverlay.whaleKey),
      );
      expect((view.painter! as WhalePainter).progress.value, 1);
      expect(controller.launchFelt, isFalse);
      controller.ready();
      await tester.pump();
      expect(controller.phase, LaunchPhase.gone);
      expect(find.byKey(LaunchOverlay.whaleKey), findsNothing);
    },
  );

  testWidgets(
    'the final pose has one sprout, two rising droplets and an open eye',
    (tester) async {
      final recorder = ui.PictureRecorder();
      const WhaleArt().paint(
        Canvas(recorder),
        const Color(0xFFFFFFFF),
        center: BrandGlyph.box.center,
        scale: 1,
      );
      final picture = recorder.endRecording();
      final bytes = await tester.runAsync(() async {
        final image = await picture.toImage(108, 108);
        final data = await image.toByteData();
        image.dispose();
        return data!;
      });
      picture.dispose();
      int alpha(int x, int y) => bytes!.getUint8((108 * y + x) * 4 + 3);
      expect(alpha(65, 29), greaterThan(190));
      expect(alpha(59, 24), 255);
      expect(alpha(54, 20), closeTo(255 * 0.78, 2));
      expect(alpha(75, 56), 255);
      expect(alpha(55, 28), 0);
      expect(alpha(63, 43), 0);
    },
  );

  testWidgets('the greeting waits until visible, then completes exactly once', (
    tester,
  ) async {
    await tester.pumpWidget(_indicator(enabled: false));
    await tester.pump(const Duration(seconds: 3));
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pumpWidget(_indicator());
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 1);
    await tester.pumpAndSettle();
    await tester.pumpWidget(_indicator());
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets(
    'the activity loop respects speed, TickerMode, reduced motion and disposal',
    (tester) async {
      final refresh = RefreshRateService.instance;
      final baseline = refresh.passiveTickerCount;
      await tester.pumpWidget(_indicator(level: 1));
      await tester.pump(const Duration(milliseconds: 200));
      expect(refresh.passiveTickerCount, baseline + 1);
      await tester.pumpWidget(_indicator(level: 4));
      expect(refresh.passiveTickerCount, baseline);
      expect(tester.binding.transientCallbackCount, 1);
      await tester.pumpWidget(_indicator(level: 0, enabled: false));
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pumpWidget(_indicator(level: 0, reduced: true));
      expect(tester.binding.transientCallbackCount, 0);
      expect(refresh.passiveTickerCount, baseline);
      await tester.pumpWidget(_indicator(level: 0));
      expect(refresh.passiveTickerCount, baseline + 1);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(refresh.passiveTickerCount, baseline);
      expect(tester.binding.transientCallbackCount, 0);
    },
  );
}

Widget _indicator({int? level, bool reduced = false, bool enabled = true}) =>
    MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: TickerMode(
        enabled: enabled,
        child: Center(
          child: WhaleIndicator(
            height: 20,
            color: BrandGlyph.light,
            level: level,
          ),
        ),
      ),
    );
