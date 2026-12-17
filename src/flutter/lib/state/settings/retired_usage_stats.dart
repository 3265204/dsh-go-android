import 'package:shared_preferences/shared_preferences.dart';

/// Remove only the old reporting queue and install ID when updating in place.
/// Conversation history, preferences for other features and credentials stay.
Future<void> purgeRetiredUsageStats() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    for (final key in const [
      'usage_stats_enabled',
      'usage_stats_opt_in',
      'usage_stats_noticed',
      'usage_stats_v4_noticed',
      'usage_stats_days',
      'usage_stats_v4_ledger',
      'usage_stats_iid',
      'usage_stats_iid_since',
      'usage_stats_failed_at',
      'usage_stats_closed_day',
    ]) {
      if (prefs.containsKey(key)) await prefs.remove(key);
    }
  } catch (_) {
    // The uploader is gone; unreadable or read-only preferences cannot trigger a send.
  }
}
