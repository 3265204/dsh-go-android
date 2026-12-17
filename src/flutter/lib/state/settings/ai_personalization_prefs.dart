import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef AiPersonalizationPrefs = ({
  bool homeAiSuggestionsEnabled,
  bool contextOptimizationEnabled,
  bool crossChatMemoryEnabled,
  bool allowSensitiveMemoryForCloud,
  bool loaded,
});

enum AiPersonalizationOption {
  homeSuggestions('home_ai_suggestions_enabled'),
  contextOptimization('context_optimization_enabled'),
  crossChatMemory('automatic_cross_chat_memory_enabled'),
  sensitiveMemoryForCloud('allow_sensitive_memory_for_cloud');

  const AiPersonalizationOption(this.key);

  final String key;
}

class AiPersonalizationPrefsController extends Notifier<AiPersonalizationPrefs> {
  static AiPersonalizationPrefs _defaults({required bool loaded}) => (
    homeAiSuggestionsEnabled: false,
    contextOptimizationEnabled: false,
    crossChatMemoryEnabled: false,
    allowSensitiveMemoryForCloud: false,
    loaded: loaded,
  );

  @override
  AiPersonalizationPrefs build() {
    _load();
    return _defaults(loaded: false);
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted) return;
      bool enabled(AiPersonalizationOption option) => prefs.get(option.key) == true;
      state = (
        homeAiSuggestionsEnabled: enabled(AiPersonalizationOption.homeSuggestions),
        contextOptimizationEnabled: enabled(AiPersonalizationOption.contextOptimization),
        crossChatMemoryEnabled: enabled(AiPersonalizationOption.crossChatMemory),
        allowSensitiveMemoryForCloud: enabled(AiPersonalizationOption.sensitiveMemoryForCloud),
        loaded: true,
      );
    } catch (_) {
      if (ref.mounted) state = _defaults(loaded: true);
    }
  }

  Future<bool> set(AiPersonalizationOption option, bool enabled) async {
    if (!state.loaded) return false;
    if (enabled && option == AiPersonalizationOption.sensitiveMemoryForCloud && !state.crossChatMemoryEnabled) {
      return false;
    }
    bool update(AiPersonalizationOption field, bool prior) => option == field ? enabled : prior;
    void apply() {
      state = (
        homeAiSuggestionsEnabled: update(AiPersonalizationOption.homeSuggestions, state.homeAiSuggestionsEnabled),
        contextOptimizationEnabled: update(
          AiPersonalizationOption.contextOptimization,
          state.contextOptimizationEnabled,
        ),
        crossChatMemoryEnabled: update(AiPersonalizationOption.crossChatMemory, state.crossChatMemoryEnabled),
        allowSensitiveMemoryForCloud: update(
          AiPersonalizationOption.sensitiveMemoryForCloud,
          state.allowSensitiveMemoryForCloud,
        ),
        loaded: true,
      );
    }

    // Stop collection and dispatch on opt-out without waiting for disk.
    final immediate = !enabled && option != AiPersonalizationOption.contextOptimization;
    if (immediate) apply();
    try {
      final saved = await (await SharedPreferences.getInstance()).setBool(option.key, enabled);
      if (!ref.mounted || !saved) return false;
      if (!immediate) apply();
      return true;
    } catch (_) {
      return false;
    }
  }
}

final aiPersonalizationPrefsProvider = NotifierProvider<AiPersonalizationPrefsController, AiPersonalizationPrefs>(
  AiPersonalizationPrefsController.new,
);
