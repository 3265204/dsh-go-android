import 'dart:async';

import 'package:dsh_app/state/settings/ai_personalization_prefs.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> open() async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(aiPersonalizationPrefsProvider).loaded, false);
    final loaded = Completer<void>();
    final sub = container.listen(aiPersonalizationPrefsProvider, (_, prefs) {
      if (prefs.loaded && !loaded.isCompleted) loaded.complete();
    }, fireImmediately: true);
    await loaded.future;
    sub.close();
    return container;
  }

  test('preferences have no implicit opt-ins and persist the four choices independently', () async {
    SharedPreferences.setMockInitialValues({});
    final first = await open();
    AiPersonalizationPrefs state() =>
        first.read(aiPersonalizationPrefsProvider);
    final prefs = first.read(aiPersonalizationPrefsProvider.notifier);
    expect(state(), (
      homeAiSuggestionsEnabled: false,
      contextOptimizationEnabled: false,
      crossChatMemoryEnabled: false,
      allowSensitiveMemoryForCloud: false,
      loaded: true,
    ));
    expect(
      await prefs.set(AiPersonalizationOption.sensitiveMemoryForCloud, true),
      false,
    );
    expect(
      await prefs.set(AiPersonalizationOption.homeSuggestions, true),
      true,
    );
    expect(
      await prefs.set(AiPersonalizationOption.contextOptimization, true),
      true,
    );
    expect(state().crossChatMemoryEnabled, false);
    expect(
      await prefs.set(AiPersonalizationOption.crossChatMemory, true),
      true,
    );
    expect(state().allowSensitiveMemoryForCloud, false);
    expect(
      await prefs.set(AiPersonalizationOption.sensitiveMemoryForCloud, true),
      true,
    );
    final pending = prefs.set(
      AiPersonalizationOption.sensitiveMemoryForCloud,
      false,
    );
    expect(state().allowSensitiveMemoryForCloud, false);
    expect(state().crossChatMemoryEnabled, true);
    expect(await pending, true);

    final restarted = await open();
    expect(restarted.read(aiPersonalizationPrefsProvider), (
      homeAiSuggestionsEnabled: true,
      contextOptimizationEnabled: true,
      crossChatMemoryEnabled: true,
      allowSensitiveMemoryForCloud: false,
      loaded: true,
    ));
  });

  test(
    'disabling ordinary memory is immediate even when other features stay on',
    () async {
      SharedPreferences.setMockInitialValues({
        AiPersonalizationOption.homeSuggestions.key: true,
        AiPersonalizationOption.crossChatMemory.key: true,
        AiPersonalizationOption.sensitiveMemoryForCloud.key: true,
      });
      final container = await open();
      final prefs = container.read(aiPersonalizationPrefsProvider.notifier);
      final saving = prefs.set(AiPersonalizationOption.crossChatMemory, false);
      expect(
        container.read(aiPersonalizationPrefsProvider).crossChatMemoryEnabled,
        false,
      );
      expect(
        container.read(aiPersonalizationPrefsProvider).homeAiSuggestionsEnabled,
        true,
      );
      expect(await saving, true);
      final restarted = await open();
      expect(
        restarted.read(aiPersonalizationPrefsProvider).crossChatMemoryEnabled,
        false,
      );
    },
  );
}
