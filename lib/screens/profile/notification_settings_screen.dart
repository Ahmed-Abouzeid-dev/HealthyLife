import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../services/repositories.dart';
import '../../services/water_repository.dart';
import '../../services/reminders/notification_preferences.dart';
import '../../services/reminders/reminder_coordinator.dart';
import '../../services/reminders/reminder_scheduler.dart';
import '../../app/app_palette.dart';
import '../../app/app_strings.dart';
import '../../widgets/app_page_header.dart';
import 'reminder_times_screen.dart';

/// HealthyLife notification preferences.
///
/// Water reminders are delivered on the device: the switch here and the one in
/// the water module write the same stored value, and [ReminderCoordinator]
/// schedules or cancels the notifications.
///
/// Activity, workout, sleep and meal reminders are daily notifications the
/// device delivers by itself, so each one has its own switch next to the water
/// one. Nothing on this screen needs the account server.
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  final WaterRepository _water = createWaterRepository();

  NotificationPreferences _preferences = NotificationPreferences.defaults;
  final Map<ReminderKind, List<String>> _times =
      <ReminderKind, List<String>>{};
  bool _waterEnabled = false;
  List<String> _waterTimes = const <String>[];
  bool _isLoading = true;

  bool get _isArabic =>
      Localizations.localeOf(context).languageCode.toLowerCase() == 'ar';

  String _text(String en, String ar) => _isArabic ? ar : en;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final preferences = await NotificationPreferences.load();
    final waterEnabled = await _water.getRemindersEnabled();
    final waterTimes = await _water.getReminderTimes();
    for (final ReminderKind kind in ReminderKind.values) {
      _times[kind] = await NotificationPreferences.timesForStored(kind);
    }
    if (!mounted) return;
    setState(() {
      _preferences = preferences;
      _waterEnabled = waterEnabled;
      _waterTimes = waterTimes;
      _isLoading = false;
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _afterChange({bool askedForPermission = false}) async {
    if (askedForPermission) {
      final granted = await ReminderScheduler.instance.requestPermission();
      if (!granted && mounted) {
        _showMessage(
          tr(context, 'notificationsAreTurnedOffForThisAppInTheSystemSettings'),
        );
      }
    }
    await ReminderCoordinator.sync(waterRepository: _water);
    await _load();
  }

  Future<void> _setGeneral(bool value) async {
    await NotificationPreferences.setGeneral(value);
    await _afterChange(askedForPermission: value);
  }

  Future<void> _setSound(bool value) async {
    await NotificationPreferences.setSound(value);
    await _afterChange();
  }

  Future<void> _setVibration(bool value) async {
    await NotificationPreferences.setVibration(value);
    await _afterChange();
  }

  Future<void> _setWater(bool value) async {
    await _water.setRemindersEnabled(value);
    await _afterChange(askedForPermission: value);
  }

  String get _waterSubtitle {
    if (!_preferences.generalEnabled) {
      return tr(context, 'pausedUntilGeneralNotificationsAreOn');
    }
    if (!_waterEnabled) {
      return tr(context, 'off');
    }
    if (_waterTimes.isEmpty) {
      return tr(context, 'on');
    }
    return _text(
      'Every day at ${_waterTimes.join(', ')}',
      'كل يوم الساعة ${_waterTimes.join('، ')}',
    );
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final isArabic = _isArabic;
    final generalEnabled = _preferences.generalEnabled;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: appPalette.background,
        appBar: AppPageHeader(title: tr(context, 'notificationSettings')),
        body: SafeArea(
          top: false,
          child: _isLoading
              ? Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.primary,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 14, 20),
                  children: [
                    _toggleRow(
                      title: tr(context, 'generalNotification'),
                      subtitle: tr(context, 'turnAllRemindersOnOrOff'),
                      value: generalEnabled,
                      onChanged: _setGeneral,
                    ),
                    _toggleRow(
                      title: tr(context, 'sound'),
                      subtitle: tr(context, 'playASoundWithEachReminder'),
                      value: _preferences.soundEnabled,
                      enabled: generalEnabled,
                      onChanged: _setSound,
                    ),
                    _toggleRow(
                      title: tr(context, 'vibration'),
                      subtitle: tr(context, 'vibrateWithEachReminder'),
                      value: _preferences.vibrationEnabled,
                      enabled: generalEnabled,
                      onChanged: _setVibration,
                    ),
                    const SizedBox(height: 10),
                    _toggleRow(
                      title: tr(context, 'waterReminders'),
                      subtitle: _waterSubtitle,
                      value: _waterEnabled,
                      enabled: generalEnabled,
                      onChanged: _setWater,
                    ),
                    _toggleRow(
                      title: tr(context, 'activityReminders'),
                      subtitle: _kindSubtitle(ReminderKind.activity),
                      value: _preferences.activityEnabled,
                      enabled: generalEnabled,
                      onChanged: (bool value) =>
                          _setKind(ReminderKind.activity, value),
                      onOpenTimes: _preferences.activityEnabled
                          ? () => _openTimes(ReminderKind.activity)
                          : null,
                    ),
                    _toggleRow(
                      title: tr(context, 'workoutReminders'),
                      subtitle: _kindSubtitle(ReminderKind.workout),
                      value: _preferences.workoutEnabled,
                      enabled: generalEnabled,
                      onChanged: (bool value) =>
                          _setKind(ReminderKind.workout, value),
                      onOpenTimes: _preferences.workoutEnabled
                          ? () => _openTimes(ReminderKind.workout)
                          : null,
                    ),
                    _toggleRow(
                      title: tr(context, 'sleepReminders'),
                      subtitle: _kindSubtitle(ReminderKind.sleep),
                      value: _preferences.sleepEnabled,
                      enabled: generalEnabled,
                      onChanged: (bool value) =>
                          _setKind(ReminderKind.sleep, value),
                      onOpenTimes: _preferences.sleepEnabled
                          ? () => _openTimes(ReminderKind.sleep)
                          : null,
                    ),
                    _toggleRow(
                      title: tr(context, 'mealReminders'),
                      subtitle: _kindSubtitle(ReminderKind.meal),
                      value: _preferences.mealEnabled,
                      enabled: generalEnabled,
                      onChanged: (bool value) =>
                          _setKind(ReminderKind.meal, value),
                      onOpenTimes: _preferences.mealEnabled
                          ? () => _openTimes(ReminderKind.meal)
                          : null,
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _toggleRow({
    required String title,
    required String subtitle,
    required bool value,
    required Future<void> Function(bool) onChanged,
    bool enabled = true,
    VoidCallback? onOpenTimes,
  }) {
    return _row(
      title: title,
      subtitle: subtitle,
      value: value,
      isEnabled: enabled,
      onChanged: onChanged,
      onOpenTimes: onOpenTimes,
    );
  }

  /// What one of the four daily reminders says under its name.
  String _kindSubtitle(ReminderKind kind) {
    if (!_preferences.generalEnabled) {
      return tr(context, 'pausedUntilGeneralNotificationsAreOn');
    }
    if (!_preferences.enabledFor(kind)) {
      return tr(context, 'off');
    }
    final String times = (_times[kind] ?? NotificationPreferences.timesFor(kind))
        .join(', ');
    return _text(
      'Every day at $times',
      'كل يوم الساعة $times',
    );
  }

  /// Opens the times of a reminder that is on. A reminder that is off has no
  /// times to edit yet, so tapping its row turns it on instead.
  Future<void> _openTimes(ReminderKind kind) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => ReminderTimesScreen(kind: kind)),
    );
    await _load();
  }

  Future<void> _setKind(ReminderKind kind, bool value) async {
    await NotificationPreferences.setEnabled(kind, value);
    await _afterChange(askedForPermission: value);
  }

  Widget _row({
    required String title,
    required String subtitle,
    required bool value,
    required bool isEnabled,
    required Future<void> Function(bool)? onChanged,
    VoidCallback? onOpenTimes,
  }) {
    final active = isEnabled && onChanged != null;
    // The whole row is the target, not just the switch: 48 high and easy to
    // hit with a thumb. A reminder that is on opens its times from the row,
    // the way the water reminder does, and the switch stays the on/off.
    return InkWell(
      onTap: !active
          ? null
          : (onOpenTimes != null ? onOpenTimes : () => onChanged(!value)),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: 2),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: active ? AppColors.text : AppColors.mutedText,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 56,
                height: 48,
                child: Center(
                  child: Transform(
                    transform: Matrix4.diagonal3Values(0.86, 0.86, 1),
                    alignment: _isArabic
                        ? Alignment.centerLeft
                        : Alignment.centerRight,
                    // Paint smaller, but keep a full-size touch target.
                    transformHitTests: false,
                    child: Switch(
                      value: value,
                      onChanged: active
                          ? (newValue) => onChanged(newValue)
                          : null,
                      thumbColor: WidgetStatePropertyAll<Color>(
                        appPalette.surface,
                      ),
                      trackColor: WidgetStateProperty.resolveWith<Color?>((
                        states,
                      ) {
                        if (!active) return appPalette.track;
                        if (states.contains(WidgetState.selected)) {
                          return AppColors.primary;
                        }
                        return appPalette.track;
                      }),
                      trackOutlineColor: WidgetStateProperty.resolveWith<Color?>(
                        (states) => states.contains(WidgetState.selected)
                            ? Colors.transparent
                            : appPalette.border,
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
