import 'dart:async';
import 'dart:convert';

import 'package:dsh_app/state/phone/access_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> loadReview() async {
    final container = ProviderContainer.test();
    final loaded = Completer<void>();
    final subscription = container.listen(accessSetupProvider, (_, next) {
      if (next.loaded) loaded.complete();
    }, fireImmediately: true);
    await loaded.future;
    subscription.close();
    return container;
  }

  test('an interrupted Android review preserves the selected steps and drops unknown feature names', () async {
    SharedPreferences.setMockInitialValues({
      AccessSetupController.prefsKey: jsonEncode({
        'features': ['files', 'alerts', 'phone', 'systemActions'],
        'reviewAll': true,
        'reviewed': ['notifications', 'removedItem'],
        'skipped': ['storage'],
        'pendingDnd': true,
      }),
    });
    final container = await loadReview();
    final setup = container.read(accessSetupProvider);
    expect(setup.loaded, isTrue);
    expect(setup.features, {AccessFeature.files, AccessFeature.phone});
    expect(setup.skipped, {AccessItem.storage});
    expect(setup.reviewed, {AccessItem.notifications});
    expect(setup.permits(AccessItem.storage), isFalse);
    expect(setup.permits(AccessItem.accessibility), isFalse);
    expect(setup.pendingDnd, isTrue);
  });

  test('reviewing Android permissions grants nothing by default', () async {
    SharedPreferences.setMockInitialValues({});
    final container = await loadReview();
    final controller = container.read(accessSetupProvider.notifier);
    await controller.startReview();
    final setup = container.read(accessSetupProvider);
    expect(setup.features, {
      AccessFeature.files,
      AccessFeature.phone,
      AccessFeature.background,
      AccessFeature.calendar,
    });
    final walk = accessWalk(setup.features!, 'samsung');
    expect(walk.where((item) => item == AccessItem.notifications), hasLength(1));
    expect(walk.where(setup.permits), isEmpty);
  });
}
