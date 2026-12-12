import '../../app/app_locale.dart';
import '../../models/medication.dart';
import '../local_medication_repository.dart';
import '../local_water_repository.dart';
import '../medication_repository.dart';
import '../water_repository.dart';
import 'notification_preferences.dart';
import 'reminder_scheduler.dart';

/// Turns the stored switches into the reminders the OS actually schedules.
///
/// Both the Settings screen and the water module call this after a change, so
/// there is one place that decides what gets scheduled.
///
/// It reads preferences through the current account scope, so it must only run
/// while an account is signed in. `main()` and the auth service call it that
/// way; running it with no account would read the guest defaults and cancel the
/// reminders of the account that owns them.
class ReminderCoordinator {
  ReminderCoordinator._();

  static Future<void> sync({
    WaterRepository? waterRepository,
    MedicationRepository? medicationRepository,
  }) async {
    final prefs = await NotificationPreferences.load();
    if (!prefs.generalEnabled) {
      await ReminderScheduler.instance.replaceAll(const <DailyReminder>[]);
      return;
    }

    final water = waterRepository ?? LocalWaterRepository();
    final reminders = <DailyReminder>[];
    final bool isArabic =
        AppLocale.current.value.languageCode.toLowerCase() == 'ar';
    if (await water.getRemindersEnabled()) {
      reminders.add(
        DailyReminder(
          id: 'water',
          title: isArabic ? 'وقت شرب المياه' : 'Time to drink water',
          body: isArabic
              ? 'اشرب كوب ماء لإكمال هدفك اليوم.'
              : 'Drink a glass of water to keep today on track.',
          times: await water.getReminderTimes(),
          playSound: prefs.soundEnabled,
          enableVibration: prefs.vibrationEnabled,
        ),
      );
    }

    // The four daily reminders the device owns: no server content is needed
    // for any of them, so they ring even with no connection.
    final Map<ReminderKind, (String, String, String)> copy =
        <ReminderKind, (String, String, String)>{
          ReminderKind.activity: (
            'وقت الحركة',
            'A short walk',
            'امشِ عشر دقائق، فالمشي المنتظم يحافظ على ضغطك ونومك.',
          ),
          ReminderKind.workout: (
            'وقت التمرين',
            'Workout time',
            'التمرين اليومي جاهز. ابدأ بعشر دقائق فقط إن كان اليوم مزدحماً.',
          ),
          ReminderKind.sleep: (
            'وقت النوم',
            'Time to sleep',
            'اقترب موعد نومك: أطفئ الشاشات وابدأ روتينك الهادئ.',
          ),
          ReminderKind.meal: (
            'وقت الوجبة',
            'Meal time',
            'حان موعد وجبتك. سجّلها بعد الأكل ليبقى حسابك اليومي دقيقاً.',
          ),
        };
    const Map<ReminderKind, String> englishBody = <ReminderKind, String>{
      ReminderKind.activity:
          'Walk for ten minutes; regular walking helps your pressure and sleep.',
      ReminderKind.workout:
          'Your daily workout is ready. Ten minutes is enough on a busy day.',
      ReminderKind.sleep:
          'Your bedtime is near: put the screens away and start winding down.',
      ReminderKind.meal:
          'Your meal is due. Log it after you eat so the day stays accurate.',
    };
    for (final ReminderKind kind in ReminderKind.values) {
      if (!prefs.enabledFor(kind)) continue;
      final (String titleAr, String titleEn, String bodyAr) = copy[kind]!;
      reminders.add(
        DailyReminder(
          id: 'reminder_${kind.name}',
          title: isArabic ? titleAr : titleEn,
          body: isArabic ? bodyAr : englishBody[kind]!,
          times: await NotificationPreferences.timesForStored(kind),
          playSound: prefs.soundEnabled,
          enableVibration: prefs.vibrationEnabled,
        ),
      );
    }

    final MedicationRepository medications =
        medicationRepository ?? LocalMedicationRepository();
    for (final Medication medication in await medications.getMedications()) {
      if (!medication.remind || medication.times.isEmpty) continue;
      reminders.add(
        DailyReminder(
          id: 'medication_${medication.id}',
          title: medication.name,
          body: isArabic
              ? 'حان موعد ${medication.name}، ${medication.dose}.'
              : 'Time for ${medication.name}, ${medication.dose}.',
          times: medication.times,
          playSound: prefs.soundEnabled,
          enableVibration: prefs.vibrationEnabled,
        ),
      );
    }

    await ReminderScheduler.instance.replaceAll(reminders);
  }
}
