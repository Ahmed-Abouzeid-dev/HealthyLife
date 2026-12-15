import 'package:flutter/material.dart';

import '../../app/app_palette.dart';
import '../../app/app_strings.dart';
import '../../app/app_theme.dart';
import '../../services/reminders/notification_preferences.dart';
import '../../services/reminders/reminder_coordinator.dart';
import '../../widgets/app_page_header.dart';

/// The times one daily reminder rings at.
///
/// The water reminder keeps its own screen; this one covers the four that live
/// in the notification settings: activity, workout, sleep and meal. Every
/// change is saved per account and rescheduled at once, so the phone rings on
/// the new time without leaving the screen.
class ReminderTimesScreen extends StatefulWidget {
  const ReminderTimesScreen({super.key, required this.kind});

  final ReminderKind kind;

  @override
  State<ReminderTimesScreen> createState() => _ReminderTimesScreenState();
}

class _ReminderTimesScreenState extends State<ReminderTimesScreen> {
  List<String> _times = const <String>[];
  bool _loading = true;

  bool get _isArabic =>
      Localizations.localeOf(context).languageCode.toLowerCase() == 'ar';

  String _text(String en, String ar) => _isArabic ? ar : en;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final List<String> times = await NotificationPreferences.timesForStored(
      widget.kind,
    );
    if (!mounted) return;
    setState(() {
      _times = times;
      _loading = false;
    });
  }

  TimeOfDay _parse(String value) {
    final List<String> parts = value.split(':');
    final int hour = int.tryParse(parts.first) ?? 8;
    final int minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return TimeOfDay(hour: hour, minute: minute);
  }

  String _store(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';

  String _display(String value) {
    final TimeOfDay time = _parse(value);
    // The stored value is a wall clock time, not a date.
    return MaterialLocalizations.of(context)
        .formatTimeOfDay(
          time,
          alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
        )
        .replaceAll('\u202f', ' ')
        .replaceAll('\u00a0', ' ');
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _save(List<String> times) async {
    setState(() => _times = times);
    await NotificationPreferences.setTimes(widget.kind, times);
    await ReminderCoordinator.sync();
  }

  Future<void> _edit(int index) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _parse(_times[index]),
    );
    if (picked == null) return;
    final String value = _store(picked);
    if (value == _times[index]) return;
    if (_times.contains(value)) {
      _say(tr(context, 'thatReminderTimeAlreadyExists'));
      return;
    }
    final List<String> updated = List<String>.from(_times)..[index] = value;
    await _save(updated);
  }

  Future<void> _add() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 15, minute: 0),
    );
    if (picked == null) return;
    final String value = _store(picked);
    if (_times.contains(value)) {
      _say(tr(context, 'thatReminderTimeAlreadyExists'));
      return;
    }
    await _save(<String>[..._times, value]);
  }

  Future<void> _remove(int index) async {
    final List<String> updated = List<String>.from(_times)..removeAt(index);
    await _save(updated);
  }

  String get _title => switch (widget.kind) {
    ReminderKind.activity => tr(context, 'activityReminders'),
    ReminderKind.workout => tr(context, 'workoutReminders'),
    ReminderKind.sleep => tr(context, 'sleepReminders'),
    ReminderKind.meal => tr(context, 'mealReminders'),
  };

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
    return Directionality(
      textDirection: _isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: appPalette.background,
        appBar: AppPageHeader(
          title: _title,
          subtitle: tr(context, 'reminderTimes'),
        ),
        body: SafeArea(
          top: false,
          child: _loading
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
                  children: <Widget>[
                    Text(
                      tr(context, 'chooseTimesThatWorkForYourDay'),
                      style: TextStyle(color: AppColors.mutedText, fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    for (int i = 0; i < _times.length; i++)
                      _timeRow(index: i),
                    _addRow(),
                    const SizedBox(height: 14),
                    Text(
                      _text(
                        'Each time rings every day. Changes are saved as you make them.',
                        'كل وقت يتكرر كل يوم. التغيير بيتحفظ أول ما تعمله.',
                      ),
                      style: TextStyle(color: AppColors.mutedText, fontSize: 12),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _timeRow({required int index}) {
    return InkWell(
      onTap: () => _edit(index),
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(vertical: 2),
          child: Row(
            children: <Widget>[
              Icon(Icons.access_time_rounded, size: 20, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _display(_times[index]),
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                tooltip: tr(context, 'removeReminder'),
                onPressed: () => _remove(index),
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _addRow() {
    return InkWell(
      onTap: _add,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(vertical: 2),
          child: Row(
            children: <Widget>[
              Icon(Icons.add_rounded, size: 20, color: AppColors.primary),
              const SizedBox(width: 10),
              Text(
                tr(context, 'addReminderTime'),
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
