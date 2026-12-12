import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/screens/profile/notification_settings_screen.dart';
import 'package:healthylife/screens/profile/reminder_times_screen.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/reminders/notification_preferences.dart';
import 'package:healthylife/services/reminders/reminder_coordinator.dart';
import 'package:healthylife/services/reminders/reminder_scheduler.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';

/// Records what the coordinator asked the OS to schedule.
class _RecordingScheduler implements ReminderScheduler {
  List<DailyReminder> last = const <DailyReminder>[];
  int permissionRequests = 0;

  @override
  bool get isAvailable => true;

  @override
  Future<void> init() async {}

  @override
  Future<void> replaceAll(List<DailyReminder> reminders) async {
    last = reminders;
  }

  @override
  Future<void> cancelAll() async {
    last = const <DailyReminder>[];
  }

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return true;
  }
}

Widget _app(Widget child, {Locale locale = const Locale('ar')}) {
  AppPalette.current = AppPalette.light;
  return MaterialApp(
    locale: locale,
    localizationsDelegates: const <LocalizationsDelegate<Object>>[
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
    theme: AppTheme.of(AppPalette.light),
    home: child,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _RecordingScheduler scheduler;

  setUp(() {
    AppPalette.current = AppPalette.light;
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
    scheduler = _RecordingScheduler();
    ReminderScheduler.instance = scheduler;
  });

  group('the four daily reminders', () {
    test('start off and stay off until asked for', () async {
      final NotificationPreferences prefs =
          await NotificationPreferences.load();
      for (final ReminderKind kind in ReminderKind.values) {
        expect(prefs.enabledFor(kind), isFalse, reason: kind.name);
      }
    });

    test('each switch is stored per account and read back', () async {
      await NotificationPreferences.setEnabled(ReminderKind.activity, true);
      await NotificationPreferences.setEnabled(ReminderKind.sleep, true);

      final NotificationPreferences prefs =
          await NotificationPreferences.load();
      expect(prefs.activityEnabled, isTrue);
      expect(prefs.sleepEnabled, isTrue);
      expect(prefs.workoutEnabled, isFalse);
      expect(prefs.mealEnabled, isFalse);
    });

    test('the coordinator schedules only the ones that are on', () async {
      await NotificationPreferences.setEnabled(ReminderKind.workout, true);

      await ReminderCoordinator.sync();

      expect(scheduler.last, hasLength(1));
      final DailyReminder reminder = scheduler.last.single;
      expect(reminder.id, 'reminder_workout');
      expect(reminder.times, NotificationPreferences.workoutTimes);
      // AppLocale defaults to English outside a running app.
      expect(reminder.title, 'Workout time');
    });

    test('all four ring at their own times once they are on', () async {
      for (final ReminderKind kind in ReminderKind.values) {
        await NotificationPreferences.setEnabled(kind, true);
      }

      await ReminderCoordinator.sync();

      expect(scheduler.last, hasLength(4));
      expect(
        scheduler.last.map((DailyReminder item) => item.id).toSet(),
        <String>{
          'reminder_activity',
          'reminder_workout',
          'reminder_sleep',
          'reminder_meal',
        },
      );
      expect(
        scheduler.last
            .firstWhere((DailyReminder item) => item.id == 'reminder_meal')
            .times,
        <String>['08:00', '13:30', '20:00'],
      );
    });

    test('general off cancels everything, even the four', () async {
      await NotificationPreferences.setEnabled(ReminderKind.meal, true);
      await NotificationPreferences.setGeneral(false);

      await ReminderCoordinator.sync();

      expect(scheduler.last, isEmpty);
    });

    test('the reminder keys belong to the signed-in account', () async {
      AccountScope.set('account-42');
      addTearDown(() => AccountScope.set(null));
      await NotificationPreferences.setEnabled(ReminderKind.activity, true);
      expect(
        AccountScope.key('healthylife_notification_activity_enabled'),
        contains('account-42'),
      );
    });
  });

  group('the settings screen', () {
    testWidgets('the four reminders are real switches now', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(const NotificationSettingsScreen()));
      await tester.pumpAndSettle();

      // Five switches: general, sound, vibration, water and the four reminders
      // share the same row widget, so count the enabled ones instead.
      expect(find.text('تذكيرات النشاط'), findsOneWidget);
      expect(find.text('تذكيرات التمارين'), findsOneWidget);
      expect(find.text('تذكيرات النوم'), findsOneWidget);
      expect(find.text('تذكيرات الوجبات'), findsOneWidget);

      // The old line about needing the account server is gone.
      expect(
        find.text('يحتاج إلى الخادم. سيُفعَّل عند ربط الحساب.'),
        findsNothing,
      );

      // Every reminder row is off, and says so.
      expect(find.text('مقفولة'), findsWidgets);

      await tester.tap(find.text('تذكيرات النوم'));
      await tester.pumpAndSettle();

      final NotificationPreferences prefs =
          await NotificationPreferences.load();
      expect(prefs.sleepEnabled, isTrue);
      expect(
        find.text('كل يوم الساعة 22:30'),
        findsOneWidget,
      );
      expect(
        scheduler.last.any((DailyReminder item) => item.id == 'reminder_sleep'),
        isTrue,
      );
    });

    testWidgets('English copy names the times too', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await NotificationPreferences.setEnabled(ReminderKind.meal, true);

      await tester.pumpWidget(
        _app(const NotificationSettingsScreen(), locale: const Locale('en')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Meal Reminders'), findsOneWidget);
      expect(find.text('Every day at 08:00, 13:30, 20:00'), findsOneWidget);
    });
  });

  group('the times of each reminder', () {
    test('are stored per account, in order, without duplicates', () async {
      await NotificationPreferences.setTimes(ReminderKind.meal, <String>[
        '20:00',
        '08:00',
        '13:30',
        '08:00',
      ]);

      expect(
        await NotificationPreferences.timesForStored(ReminderKind.meal),
        <String>['08:00', '13:30', '20:00'],
      );
    });

    test('fall back to the shipped times when none were chosen', () async {
      expect(
        await NotificationPreferences.timesForStored(ReminderKind.sleep),
        NotificationPreferences.sleepTimes,
      );
    });

    test('the coordinator schedules the chosen times, not the defaults',
        () async {
      await NotificationPreferences.setEnabled(ReminderKind.activity, true);
      await NotificationPreferences.setTimes(
        ReminderKind.activity,
        <String>['07:15'],
      );

      await ReminderCoordinator.sync();

      expect(scheduler.last.single.times, <String>['07:15']);
    });

    test('a new time reschedules straight away', () async {
      await NotificationPreferences.setEnabled(ReminderKind.workout, true);
      await ReminderCoordinator.sync();
      expect(scheduler.last.single.times, NotificationPreferences.workoutTimes);

      await NotificationPreferences.setTimes(
        ReminderKind.workout,
        <String>['06:30', '21:00'],
      );
      await ReminderCoordinator.sync();

      expect(scheduler.last.single.times, <String>['06:30', '21:00']);
    });

    testWidgets('a reminder that is on opens its times from the row', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await NotificationPreferences.setEnabled(ReminderKind.sleep, true);
      await NotificationPreferences.setTimes(
        ReminderKind.sleep,
        <String>['23:15'],
      );

      await tester.pumpWidget(_app(const NotificationSettingsScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تذكيرات النوم'));
      await tester.pumpAndSettle();

      expect(find.byType(ReminderTimesScreen), findsOneWidget);
      // One saved time is one row; the time itself is formatted for the locale.
      expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);
      expect(find.text('إضافة وقت تذكير'), findsOneWidget);
    });

    testWidgets('removing a time saves it and reschedules', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await NotificationPreferences.setEnabled(ReminderKind.meal, true);

      await tester.pumpWidget(
        _app(const ReminderTimesScreen(kind: ReminderKind.meal)),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.delete_outline_rounded), findsNWidgets(3));
      await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
      await tester.pumpAndSettle();

      expect(
        await NotificationPreferences.timesForStored(ReminderKind.meal),
        hasLength(2),
      );
      expect(scheduler.last.single.times, hasLength(2));
    });
  });
}
