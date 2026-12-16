import 'package:dsh_app/clipboard/paste_button_messenger.dart';
import 'package:dsh_app/ui/theme/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Use the app binding: TestWidgetsFlutterBinding has its own frame clock.
  final binding = ClipboardBinding();

  test('flings and fluid transitions keep engine time after slow and idle frames', () {
    final motion = const BouncingScrollPhysics().createBallisticSimulation(
      FixedScrollMetrics(
        minScrollExtent: 0,
        maxScrollExtent: 5000,
        pixels: 300,
        viewportDimension: 600,
        axisDirection: AxisDirection.down,
        devicePixelRatio: 2,
      ),
      1800,
    )!;
    final fling = AnimationController.unbounded(vsync: const TestVSync())..animateWith(motion);
    final push = AnimationController(vsync: const TestVSync(), duration: AppMotion.pushFluid)..forward();
    addTearDown(fling.dispose);
    addTearDown(push.dispose);

    void frame(int elapsedMs) {
      binding.handleBeginFrame(Duration(milliseconds: 1000 + elapsedMs));
      binding.handleDrawFrame();
    }

    frame(0);
    frame(8);
    frame(88);
    expect(fling.value, closeTo(motion.x(0.088), 0.001));
    expect(push.lastElapsedDuration, const Duration(milliseconds: 88));

    frame(AppMotion.pushFluid.inMilliseconds + 8);
    expect(push.isCompleted, isTrue);
    frame(900);
    expect(binding.currentSystemFrameTimeStamp, const Duration(milliseconds: 1900));
  });
}
