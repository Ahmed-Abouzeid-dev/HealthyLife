import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/screens/health/health_home_screen.dart';
import 'package:healthylife/screens/health/health_screens.dart';
import 'package:healthylife/screens/sleep/sleep_home_screen.dart';
import 'package:healthylife/models/medical_history.dart';
import 'package:healthylife/models/lab_report.dart';
import 'package:healthylife/models/medication.dart';
import 'package:healthylife/models/vitals.dart';
import 'package:healthylife/services/lab_reading_repository.dart';
import 'package:healthylife/services/local_blood_pressure_repository.dart';
import 'package:healthylife/services/local_blood_sugar_repository.dart';
import 'package:healthylife/services/local_medical_history_repository.dart';
import 'package:healthylife/services/local_medication_repository.dart';
import 'package:healthylife/services/local_weight_repository.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';

/// The Health tab that came in from PR #76: the sections list plus the five
/// inner screens (labs, measurements, medical history, medication reminders,
/// drug guide). These tests pin down what each screen shows, that the list
/// opens every one of them, that the four load states draw, and that nothing
/// overflows on a phone-sized screen in either language or theme.

Widget _app(
  Widget child, {
  Locale locale = const Locale('ar'),
  AppPalette? palette,
}) {
  final AppPalette chosen = palette ?? AppPalette.light;
  AppPalette.current = chosen;
  return MaterialApp(
    locale: locale,
    localizationsDelegates: const <LocalizationsDelegate<Object>>[
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
    theme: AppTheme.of(chosen),
    home: child,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AppPalette.current = AppPalette.light;
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
  });

  group('health tab sections list', () {
    testWidgets('lists the six sections in Arabic', (WidgetTester tester) async {
      await tester.pumpWidget(_app(HealthHomeScreen()));

      expect(find.text('صحة'), findsOneWidget);
      expect(find.text('النوم والتحاليل والقياسات والأدوية'), findsOneWidget);
      for (final String title in <String>[
        'النوم',
        'قراءة التحاليل',
        'متابعة القياسات',
        'التاريخ المرضي',
        'تذكير الأدوية',
        'دليل الدواء',
      ]) {
        expect(find.text(title), findsOneWidget, reason: 'missing $title');
      }
      expect(find.text('هذا ليس تشخيصًا، والطبيب هو من يقرر.'), findsOneWidget);
    });

    testWidgets('switches to English with the app language', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(HealthHomeScreen(), locale: const Locale('en')),
      );

      expect(find.text('Health'), findsOneWidget);
      for (final String title in <String>[
        'Sleep',
        'Lab reading',
        'Measurements',
        'Medical history',
        'Medication reminders',
        'Drug guide',
      ]) {
        expect(find.text(title), findsOneWidget, reason: 'missing $title');
      }
    });

    testWidgets('shows the back arrow only when a back callback is given', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(HealthHomeScreen()));
      expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);

      int taps = 0;
      await tester.pumpWidget(
        _app(HealthHomeScreen(onBack: () => taps++)),
      );
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      expect(taps, 1);
    });

    final Map<String, Type> cardTargets = <String, Type>{
      'قراءة التحاليل': LabReadingScreen,
      'متابعة القياسات': MeasurementsScreen,
      'التاريخ المرضي': MedicalHistoryScreen,
      'تذكير الأدوية': MedicationRemindersScreen,
      'دليل الدواء': DrugGuideScreen,
    };

    for (final MapEntry<String, Type> entry in cardTargets.entries) {
      testWidgets('${entry.key} opens ${entry.value}', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(_app(HealthHomeScreen()));
        await tester.tap(find.text(entry.key));
        await tester.pumpAndSettle();
        expect(find.byType(entry.value), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the sleep card opens the sleep screen', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(HealthHomeScreen()));
      await tester.tap(find.text('النوم'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(SleepHomeScreen), findsOneWidget);
    });
  });

  group('lab reading', () {
    testWidgets('shows the header, the two input modes and the read button', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(LabReadingScreen(repository: _FakeLabs())));
      await tester.pumpAndSettle();

      expect(find.text('قراءة التحاليل'), findsOneWidget);
      expect(find.text('ارفع صورة أو اكتب الأرقام'), findsOneWidget);
      expect(find.text('رفع ملف'), findsOneWidget);
      expect(find.text('كتابة الأرقام'), findsOneWidget);
      expect(find.text('لم يتم اختيار ملف بعد'), findsOneWidget);
      expect(find.text('اقرأ النتيجة'), findsOneWidget);
      expect(find.text('يُقرأ النص ولا تُحفظ الصورة.'), findsWidgets);
    });

    testWidgets('the read button does nothing until there is input', (
      WidgetTester tester,
    ) async {
      final _FakeLabs labs = _FakeLabs();
      await tester.pumpWidget(_app(LabReadingScreen(repository: labs)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('اقرأ النتيجة'));
      await tester.pumpAndSettle();
      expect(labs.calls, isEmpty);
    });

    testWidgets('typed numbers are read and shown with their ranges', (
      WidgetTester tester,
    ) async {
      final _FakeLabs labs = _FakeLabs();
      await tester.pumpWidget(_app(LabReadingScreen(repository: labs)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('كتابة الأرقام'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Hemoglobin 11.2');
      await tester.pumpAndSettle();
      await tester.tap(find.text('اقرأ النتيجة'));
      await tester.pumpAndSettle();

      expect(labs.calls, <String>['text']);
      expect(labs.lastText, 'Hemoglobin 11.2');
      expect(find.textContaining('قرينا قيمتين'), findsOneWidget);
      expect(find.text('الهيموجلوبين · 11.2 g/dL'), findsOneWidget);
      expect(find.text('منخفض'), findsOneWidget);
      expect(find.text('13 - 17'), findsOneWidget);
      expect(find.textContaining('أعد التحليل'), findsOneWidget);
    });

    testWidgets('an upload with no readable text asks for the numbers', (
      WidgetTester tester,
    ) async {
      final _FakeLabs labs = _FakeLabs(needsText: true);
      await tester.pumpWidget(_app(LabReadingScreen(repository: labs)));
      await tester.pumpAndSettle();

      // Nothing is picked in a test, so the numbers box is where the message
      // can be reached from: read with text, the fake answers needs_text.
      await tester.tap(find.text('كتابة الأرقام'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'anything');
      await tester.pumpAndSettle();
      await tester.tap(find.text('اقرأ النتيجة'));
      await tester.pumpAndSettle();

      expect(
        find.text('الملف مافيهوش نص مقروء. اكتب الأرقام بدلًا منه.'),
        findsOneWidget,
      );
    });

    testWidgets('a failed read offers a retry', (WidgetTester tester) async {
      final _FakeLabs labs = _FakeLabs(fail: true);
      await tester.pumpWidget(_app(LabReadingScreen(repository: labs)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('كتابة الأرقام'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'x');
      await tester.pumpAndSettle();
      await tester.tap(find.text('اقرأ النتيجة'));
      await tester.pumpAndSettle();

      expect(find.text('تعذّر تحميل البيانات.'), findsOneWidget);
      expect(find.text('حاول مرة أخرى'), findsOneWidget);
    });

    testWidgets('the empty state replaces the results', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(LabReadingScreen(state: HealthLoadState.empty, repository: _FakeLabs())),
      );

      expect(find.text('لم تُقرأ نتيجة بعد.'), findsWidgets);
      expect(find.text('الهيموجلوبين · 11.2 g/dL'), findsNothing);
    });
  });

  group('measurements', () {
    testWidgets('shows the form and the readings on the device', (
      WidgetTester tester,
    ) async {
      final LocalBloodPressureRepository pressure =
          LocalBloodPressureRepository();
      await pressure.addReading(
        systolic: 120,
        diastolic: 80,
        measuredAt: DateTime.now(),
      );
      final LocalBloodSugarRepository sugar = LocalBloodSugarRepository();
      await sugar.addReading(
        value: 96,
        context: BloodSugarContext.fasting,
        measuredAt: DateTime.now(),
      );
      final LocalWeightRepository weight = LocalWeightRepository();
      await weight.addEntry(weightKg: 78.4, recordedAt: DateTime.now());

      await tester.pumpWidget(
        _app(
          MeasurementsScreen(
            pressureRepository: pressure,
            sugarRepository: sugar,
            weightRepository: weight,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('متابعة القياسات'), findsOneWidget);
      expect(find.text('ضغط، سكر، وزن'), findsOneWidget);
      expect(find.text('ضغط'), findsOneWidget);
      expect(find.text('سكر'), findsOneWidget);
      expect(find.text('وزن'), findsOneWidget);
      expect(find.text('حفظ القياس'), findsOneWidget);
      expect(find.text('اقرأ الاتجاه'), findsOneWidget);
      expect(find.textContaining('ضغط الدم · 120/80'.split(' · ').first), findsOneWidget);
      expect(find.textContaining('سكر صائم'), findsOneWidget);
      expect(find.textContaining('الوزن ·'), findsOneWidget);
      expect(find.text('طبيعي'), findsNWidgets(2));
    });

    testWidgets('saving a pressure reading stores it and shows it', (
      WidgetTester tester,
    ) async {
      final LocalBloodPressureRepository pressure =
          LocalBloodPressureRepository();
      await tester.pumpWidget(
        _app(
          MeasurementsScreen(
            pressureRepository: pressure,
            sugarRepository: LocalBloodSugarRepository(),
            weightRepository: LocalWeightRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('لا توجد قياسات مسجلة بعد.'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(0), '130');
      await tester.enterText(find.byType(TextField).at(1), '85');
      await tester.tap(find.text('حفظ القياس'));
      await tester.pumpAndSettle();

      expect((await pressure.getReadings()).length, 1);
      expect(find.textContaining('ضغط الدم · 130/85'.split(' · ').first), findsOneWidget);
      expect(find.text('مرتفع قليلاً'), findsOneWidget);
    });

    testWidgets('saving a sugar reading keeps its context', (
      WidgetTester tester,
    ) async {
      final LocalBloodSugarRepository sugar = LocalBloodSugarRepository();
      await tester.pumpWidget(
        _app(
          MeasurementsScreen(
            pressureRepository: LocalBloodPressureRepository(),
            sugarRepository: sugar,
            weightRepository: LocalWeightRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('سكر'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), '145');
      await tester.tap(find.text('بعد الأكل'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('حفظ القياس'));
      await tester.pumpAndSettle();

      final List<BloodSugarReading> readings = await sugar.getReadings();
      expect(readings.length, 1);
      expect(readings.single.value, 145);
      expect(readings.single.context, BloodSugarContext.afterMeal);
      expect(find.textContaining('سكر بعد الأكل · 145'.split(' · ').first), findsOneWidget);
    });

    testWidgets('a value that is not a number is refused', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          MeasurementsScreen(
            pressureRepository: LocalBloodPressureRepository(),
            sugarRepository: LocalBloodSugarRepository(),
            weightRepository: LocalWeightRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'abc');
      await tester.enterText(find.byType(TextField).at(1), '80');
      await tester.tap(find.text('حفظ القياس'));
      await tester.pumpAndSettle();

      expect(find.text('اكتب الانقباضي والانبساطي بالأرقام.'), findsOneWidget);
    });

    testWidgets('empty and error states', (WidgetTester tester) async {
      await tester.pumpWidget(
        _app(
          MeasurementsScreen(
            state: HealthLoadState.empty,
            pressureRepository: LocalBloodPressureRepository(),
            sugarRepository: LocalBloodSugarRepository(),
            weightRepository: LocalWeightRepository(),
          ),
        ),
      );
      expect(find.text('لا توجد قياسات مسجلة بعد.'), findsOneWidget);
      expect(find.textContaining('ضغط الدم · 120/80'.split(' · ').first), findsNothing);

      await tester.pumpWidget(
        _app(
          MeasurementsScreen(
            state: HealthLoadState.error,
            pressureRepository: LocalBloodPressureRepository(),
            sugarRepository: LocalBloodSugarRepository(),
            weightRepository: LocalWeightRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('تعذّر تحميل البيانات.'), findsOneWidget);
      expect(find.text('حاول مرة أخرى'), findsOneWidget);
    });
  });

  group('medical history', () {
    testWidgets('shows the four groups and their items', (
      WidgetTester tester,
    ) async {
      final LocalMedicalHistoryRepository repository =
          LocalMedicalHistoryRepository();
      await repository.save(
        const MedicalHistory(
          allergies: <String>['البنسلين', 'الفول السوداني'],
          conditions: <String>['ارتفاع ضغط الدم'],
          surgeries: <String>['استئصال الزائدة 2019'],
          family: <String>['سكري من الدرجة الثانية'],
        ),
      );

      await tester.pumpWidget(
        _app(MedicalHistoryScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      expect(find.text('التاريخ المرضي'), findsOneWidget);
      for (final String group in <String>[
        'الحساسية',
        'أمراض مزمنة',
        'عمليات سابقة',
        'تاريخ عائلي',
      ]) {
        expect(find.text(group), findsOneWidget, reason: 'missing $group');
      }
      for (final String item in <String>[
        'البنسلين',
        'الفول السوداني',
        'ارتفاع ضغط الدم',
        'استئصال الزائدة 2019',
        'سكري من الدرجة الثانية',
      ]) {
        expect(find.text(item), findsOneWidget, reason: 'missing $item');
      }
      expect(find.text('إضافة'), findsNWidgets(4));
    });

    testWidgets('adding an item saves it and shows it', (
      WidgetTester tester,
    ) async {
      final LocalMedicalHistoryRepository repository =
          LocalMedicalHistoryRepository();
      await tester.pumpWidget(
        _app(MedicalHistoryScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'البنسلين');
      await tester.tap(find.text('إضافة').first);
      await tester.pumpAndSettle();

      expect((await repository.getHistory()).allergies, <String>['البنسلين']);
      expect(find.text('البنسلين'), findsOneWidget);
    });

    testWidgets('a suggestion adds its item in one tap', (
      WidgetTester tester,
    ) async {
      final LocalMedicalHistoryRepository repository =
          LocalMedicalHistoryRepository();
      await tester.pumpWidget(
        _app(MedicalHistoryScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('الأسبرين'));
      await tester.pumpAndSettle();

      expect((await repository.getHistory()).allergies, <String>['الأسبرين']);
    });

    testWidgets('removing an item takes it out of the store', (
      WidgetTester tester,
    ) async {
      final LocalMedicalHistoryRepository repository =
          LocalMedicalHistoryRepository();
      await repository.save(
        const MedicalHistory(allergies: <String>['البنسلين']),
      );
      await tester.pumpWidget(
        _app(MedicalHistoryScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('البنسلين'));
      await tester.pumpAndSettle();

      expect((await repository.getHistory()).allergies, isEmpty);
    });

    testWidgets('empty state shows the note and the groups', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          MedicalHistoryScreen(
            state: HealthLoadState.empty,
            repository: LocalMedicalHistoryRepository(),
          ),
        ),
      );
      expect(find.text('لم تُضف عناصر بعد.'), findsOneWidget);
      expect(find.text('الحساسية'), findsOneWidget);
    });
  });

  group('medication reminders', () {
    testWidgets('shows the form and the medications on the device', (
      WidgetTester tester,
    ) async {
      final LocalMedicationRepository repository = LocalMedicationRepository();
      await repository.addMedication(
        name: 'فيتامين د 1000',
        dose: 'حبة واحدة',
        times: <String>['08:00', '20:00'],
        note: 'بعد الأكل',
      );

      await tester.pumpWidget(
        _app(MedicationRemindersScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      expect(find.text('تذكير الأدوية'), findsOneWidget);
      expect(find.text('دواء واحد · تذكير لكل جرعة'), findsOneWidget);
      expect(find.text('إضافة موعد'), findsOneWidget);
      expect(find.text('فيتامين د 1000'), findsOneWidget);
      expect(
        find.textContaining('حبة واحدة · بعد الأكل ·'),
        findsOneWidget,
      );
    });

    testWidgets('adding a medication saves it and shows it', (
      WidgetTester tester,
    ) async {
      final LocalMedicationRepository repository = LocalMedicationRepository();
      await tester.pumpWidget(
        _app(MedicationRemindersScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'ميتفورمين 500');
      await tester.enterText(find.byType(TextField).at(1), 'حبة');
      await tester.tap(find.text('إضافة موعد'));
      await tester.pumpAndSettle();
      // The time picker's confirm action is the last button of the dialog.
      await tester.tap(find.byType(TextButton).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('إضافة دواء'));
      await tester.pumpAndSettle();

      final List<Medication> saved = await repository.getMedications();
      expect(saved.length, 1);
      expect(saved.single.name, 'ميتفورمين 500');
      expect(saved.single.times.length, 1);
      expect(find.text('ميتفورمين 500'), findsOneWidget);
    });

    testWidgets('a medication without a time is refused', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          MedicationRemindersScreen(
            repository: LocalMedicationRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'دواء');
      await tester.enterText(find.byType(TextField).at(1), 'حبة');
      await tester.tap(find.text('إضافة دواء'));
      await tester.pumpAndSettle();

      expect(
        find.text('اكتب اسم الدواء وجرعته وموعدًا واحدًا على الأقل.'),
        findsOneWidget,
      );
    });

    testWidgets('tapping a medication logs its dose', (
      WidgetTester tester,
    ) async {
      final LocalMedicationRepository repository = LocalMedicationRepository();
      await repository.addMedication(
        name: 'أوميغا 3',
        dose: 'كبسولة',
        times: <String>['13:00'],
      );
      await tester.pumpWidget(
        _app(MedicationRemindersScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('أوميغا 3'));
      await tester.pumpAndSettle();

      final List<Medication> saved = await repository.getMedications();
      expect(saved.single.takenToday(DateTime.now()), 1);
      expect(find.textContaining('تم اليوم 1 من 1'), findsOneWidget);
    });

    testWidgets('empty state', (WidgetTester tester) async {
      await tester.pumpWidget(
        _app(
          MedicationRemindersScreen(
            state: HealthLoadState.empty,
            repository: LocalMedicationRepository(),
          ),
        ),
      );
      expect(find.text('لم تُضف أدوية بعد.'), findsOneWidget);
    });
  });

  group('load state card', () {
    testWidgets('draws nothing when ready', (WidgetTester tester) async {
      await tester.pumpWidget(
        _app(
          const Scaffold(
            body: HealthStateCard(state: HealthLoadState.ready),
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(TextButton), findsNothing);
      expect(find.byType(Icon), findsNothing);
    });

    testWidgets('loading draws a spinner', (WidgetTester tester) async {
      await tester.pumpWidget(
        _app(
          const Scaffold(
            body: HealthStateCard(state: HealthLoadState.loading),
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('empty draws the default message', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const Scaffold(
            body: HealthStateCard(state: HealthLoadState.empty),
          ),
        ),
      );
      expect(find.text('لا توجد بيانات بعد.'), findsOneWidget);
    });

    testWidgets('error retries through the callback', (
      WidgetTester tester,
    ) async {
      int retries = 0;
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: HealthStateCard(
              state: HealthLoadState.error,
              onRetry: () => retries++,
            ),
          ),
        ),
      );

      await tester.tap(find.text('حاول مرة أخرى'));
      expect(retries, 1);
    });

    testWidgets('a custom message wins over the default', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const Scaffold(
            body: HealthStateCard(
              state: HealthLoadState.empty,
              message: 'مخصص',
            ),
          ),
        ),
      );
      expect(find.text('مخصص'), findsOneWidget);
      expect(find.text('لا توجد بيانات بعد.'), findsNothing);
    });
  });

  group('theme and phone width', () {
    final Map<String, Widget> screens = <String, Widget>{
      'health tab': HealthHomeScreen(),
      'labs': LabReadingScreen(),
      'measurements': MeasurementsScreen(),
      'history': MedicalHistoryScreen(),
      'medications': MedicationRemindersScreen(),
      'drug guide': DrugGuideScreen(),
    };

    for (final String name in screens.keys) {
      for (final Size size in <Size>[Size(360, 640), Size(411, 866)]) {
        testWidgets('$name lays out at ${size.width.toInt()} wide', (
          WidgetTester tester,
        ) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(_app(screens[name]!));
          await tester.pump();
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            _app(screens[name]!, locale: const Locale('en')),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('inner screens follow the dark palette', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(MeasurementsScreen(), palette: AppPalette.dark),
      );

      final Text title = tester.widget<Text>(find.text('متابعة القياسات'));
      expect(title.style?.color, AppPalette.dark.text);

      final Scaffold scaffold = tester.widget<Scaffold>(
        find.byType(Scaffold),
      );
      expect(scaffold.backgroundColor, AppPalette.dark.background);
    });

    testWidgets('the health tab follows the dark palette', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(HealthHomeScreen(), palette: AppPalette.dark),
      );

      final Text title = tester.widget<Text>(find.text('صحة'));
      expect(title.style?.color, AppPalette.dark.text);
    });
  });

  group('edge cases', () {
    testWidgets('removing the last history item shows the empty note', (
      WidgetTester tester,
    ) async {
      final LocalMedicalHistoryRepository repository =
          LocalMedicalHistoryRepository();
      await repository.save(
        const MedicalHistory(allergies: <String>['البنسلين']),
      );
      await tester.pumpWidget(
        _app(MedicalHistoryScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('البنسلين'));
      await tester.pumpAndSettle();

      expect((await repository.getHistory()).isEmpty, isTrue);
      expect(find.text('لم تُضف عناصر بعد.'), findsOneWidget);
    });

    testWidgets('the same history item is not added twice', (
      WidgetTester tester,
    ) async {
      final LocalMedicalHistoryRepository repository =
          LocalMedicalHistoryRepository();
      await tester.pumpWidget(
        _app(MedicalHistoryScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'البنسلين');
      await tester.tap(find.text('إضافة').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'البنسلين');
      await tester.tap(find.text('إضافة').first);
      await tester.pumpAndSettle();

      expect((await repository.getHistory()).allergies, <String>['البنسلين']);
      expect(find.text('البنسلين'), findsOneWidget);
    });

    testWidgets('deleting a medication asks first and then removes it', (
      WidgetTester tester,
    ) async {
      final LocalMedicationRepository repository = LocalMedicationRepository();
      await repository.addMedication(
        name: 'أوميغا 3',
        dose: 'كبسولة',
        times: <String>['13:00'],
      );
      await tester.pumpWidget(
        _app(MedicationRemindersScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text('حذف الدواء'), findsOneWidget);

      await tester.tap(find.text('حذف'));
      await tester.pumpAndSettle();

      expect(await repository.getMedications(), isEmpty);
      expect(find.text('لم تُضف أدوية بعد.'), findsOneWidget);
    });

    testWidgets('marking the same dose twice counts once', (
      WidgetTester tester,
    ) async {
      final LocalMedicationRepository repository = LocalMedicationRepository();
      await repository.addMedication(
        name: 'ميتفورمين 500',
        dose: 'حبة',
        times: <String>['08:00'],
      );
      await tester.pumpWidget(
        _app(MedicationRemindersScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('ميتفورمين 500'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ميتفورمين 500'));
      await tester.pumpAndSettle();

      final Medication saved = (await repository.getMedications()).single;
      expect(saved.takenToday(DateTime.now()), 1);
      expect(find.textContaining('تم اليوم 1 من 1'), findsOneWidget);
    });

    testWidgets('a sugar value of zero is refused with a message', (
      WidgetTester tester,
    ) async {
      final LocalBloodSugarRepository sugar = LocalBloodSugarRepository();
      await tester.pumpWidget(
        _app(
          MeasurementsScreen(
            pressureRepository: LocalBloodPressureRepository(),
            sugarRepository: sugar,
            weightRepository: LocalWeightRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('سكر'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), '0');
      await tester.tap(find.text('حفظ القياس'));
      await tester.pumpAndSettle();

      expect(await sugar.getReadings(), isEmpty);
      expect(find.text('تعذّر حفظ القياس. تحقّق من القيم.'), findsOneWidget);
    });

    testWidgets('a weight reading is saved and listed', (
      WidgetTester tester,
    ) async {
      final LocalWeightRepository weight = LocalWeightRepository();
      await tester.pumpWidget(
        _app(
          MeasurementsScreen(
            pressureRepository: LocalBloodPressureRepository(),
            sugarRepository: LocalBloodSugarRepository(),
            weightRepository: weight,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('وزن'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), '81.2');
      await tester.tap(find.text('حفظ القياس'));
      await tester.pumpAndSettle();

      expect((await weight.getEntries()).single.weightKg, 81.2);
      expect(find.textContaining('81.2'), findsOneWidget);
    });
  });

/// Answers a lab read without the network.
}

class _FakeLabs implements LabReadingRepository {
  _FakeLabs({this.needsText = false, this.fail = false});

  final bool needsText;
  final bool fail;
  final List<String> calls = <String>[];
  String lastText = '';

  @override
  Future<LabReport> readText({
    required String text,
    required String lang,
    required String sex,
  }) async {
    calls.add('text');
    lastText = text;
    if (fail) throw StateError('boom');
    if (needsText) {
      return const LabReport(
        status: 'needs_text',
        source: 'image',
        values: <LabValue>[],
        readCount: 0,
        outOfRangeCount: 0,
      );
    }
    return _report();
  }

  @override
  Future<LabReport> readFile({
    required List<int> bytes,
    required String fileName,
    required String lang,
    required String sex,
  }) async {
    calls.add('file');
    if (fail) throw StateError('boom');
    return _report();
  }

  static LabReport _report() => const LabReport(
    status: 'ok',
    source: 'text',
    readCount: 2,
    outOfRangeCount: 1,
    summaryAr: 'قرينا قيمتين من التحليل، واحدة أقل من المدى.',
    summaryEn: 'We read 2 values, one below the range.',
    nextStepsAr: 'أعد التحليل صائمًا\nراجع الطبيب',
    nextStepsEn: 'Repeat the test fasting\nSee your doctor',
    values: <LabValue>[
      LabValue(
        id: 'hemoglobin',
        nameEn: 'Hemoglobin',
        nameAr: 'الهيموجلوبين',
        value: '11.2',
        unit: 'g/dL',
        rangeText: '13 - 17',
        status: 'low',
        labelAr: 'منخفض',
        labelEn: 'Low',
      ),
      LabValue(
        id: 'glucose_fasting',
        nameEn: 'Fasting glucose',
        nameAr: 'سكر صائم',
        value: '96',
        unit: 'mg/dL',
        rangeText: '70 - 99',
        status: 'normal',
        labelAr: 'طبيعي',
        labelEn: 'Normal',
      ),
    ],
  );
}
