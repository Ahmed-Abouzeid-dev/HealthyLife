import 'package:shared_preferences/shared_preferences.dart';

import '../account_scope.dart';

/// The kinds of reminder the device delivers on its own.
///
/// Every one of them is a daily local notification: nothing here needs the
/// account server. The water reminder keeps its times in the water module;
/// these four use the times below.
enum ReminderKind { activity, workout, sleep, meal }

/// Notification switches, stored per account.
class NotificationPreferences {
  const NotificationPreferences({
    required this.generalEnabled,
    required this.soundEnabled,
    required this.vibrationEnabled,
    this.activityEnabled = false,
    this.workoutEnabled = false,
    this.sleepEnabled = false,
    this.mealEnabled = false,
  });

  final bool generalEnabled;
  final bool soundEnabled;
  final bool vibrationEnabled;

  /// The four daily reminders. They start off, so nothing rings that the
  /// person did not ask for.
  final bool activityEnabled;
  final bool workoutEnabled;
  final bool sleepEnabled;
  final bool mealEnabled;

  /// When each reminder rings, in `HH:mm`. The water module keeps its own.
  static const List<String> activityTimes = <String>['18:00'];
  static const List<String> workoutTimes = <String>['19:00'];
  static const List<String> sleepTimes = <String>['22:30'];
  static const List<String> mealTimes = <String>['08:00', '13:30', '20:00'];

  static const NotificationPreferences defaults = NotificationPreferences(
    generalEnabled: true,
    soundEnabled: true,
    vibrationEnabled: false,
  );

  bool enabledFor(ReminderKind kind) => switch (kind) {
    ReminderKind.activity => activityEnabled,
    ReminderKind.workout => workoutEnabled,
    ReminderKind.sleep => sleepEnabled,
    ReminderKind.meal => mealEnabled,
  };

  /// The times the person chose, or the ones the reminder ships with.
  static Future<List<String>> timesForStored(ReminderKind kind) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? stored = prefs.getStringList(_timesKey(kind));
    if (stored == null || stored.isEmpty) return timesFor(kind);
    return List<String>.unmodifiable(stored.toList()..sort());
  }

  /// Saves the times and keeps them in `HH:mm` order, so the list reads like a
  /// day and two identical times can never both be scheduled.
  static Future<void> setTimes(ReminderKind kind, List<String> times) async {
    final List<String> clean = <String>{
      for (final String value in times)
        if (value.trim().isNotEmpty) value.trim(),
    }.toList()..sort();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_timesKey(kind), clean);
  }

  static List<String> timesFor(ReminderKind kind) => switch (kind) {
    ReminderKind.activity => activityTimes,
    ReminderKind.workout => workoutTimes,
    ReminderKind.sleep => sleepTimes,
    ReminderKind.meal => mealTimes,
  };

  // Same key names as before accounts existed, so the first account on the
  // device claims the values the user already chose.
  static String get generalKey =>
      AccountScope.key('healthylife_notification_general_enabled');
  static String get soundKey =>
      AccountScope.key('healthylife_notification_sound_enabled');
  static String get vibrationKey =>
      AccountScope.key('healthylife_notification_vibration_enabled');

  static String _kindKey(ReminderKind kind) =>
      AccountScope.key('healthylife_notification_${kind.name}_enabled');

  static String _timesKey(ReminderKind kind) =>
      AccountScope.key('healthylife_notification_${kind.name}_times');

  static Future<NotificationPreferences> load() async {
    final prefs = await SharedPreferences.getInstance();
    bool read(String key, bool fallback) => prefs.getBool(key) ?? fallback;
    return NotificationPreferences(
      generalEnabled: read(generalKey, defaults.generalEnabled),
      soundEnabled: read(soundKey, defaults.soundEnabled),
      vibrationEnabled: read(vibrationKey, defaults.vibrationEnabled),
      activityEnabled: read(_kindKey(ReminderKind.activity), false),
      workoutEnabled: read(_kindKey(ReminderKind.workout), false),
      sleepEnabled: read(_kindKey(ReminderKind.sleep), false),
      mealEnabled: read(_kindKey(ReminderKind.meal), false),
    );
  }

  static Future<void> setGeneral(bool value) => _write(generalKey, value);

  static Future<void> setSound(bool value) => _write(soundKey, value);

  static Future<void> setVibration(bool value) => _write(vibrationKey, value);

  static Future<void> setEnabled(ReminderKind kind, bool value) =>
      _write(_kindKey(kind), value);

  static Future<void> _write(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }
}
