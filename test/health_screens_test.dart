import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/screens/health/health_home_screen.dart';
import 'package:healthylife/screens/health/health_screens.dart';
import 'package:healthylife/screens/sleep/sleep_home_screen.dart';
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
      await tester.pumpWidget(_app(const HealthHomeScreen()));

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
        _app(const HealthHomeScreen(), locale: const Locale('en')),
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
      await tester.pumpWidget(_app(const HealthHomeScreen()));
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
        await tester.pumpWidget(_app(const HealthHomeScreen()));
        await tester.tap(find.text(entry.key));
        await tester.pumpAndSettle();
        expect(find.byType(entry.value), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the sleep card opens the sleep screen', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(const HealthHomeScreen()));
      await tester.tap(find.text('النوم'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(SleepHomeScreen), findsOneWidget);
    });
  });

  group('lab reading', () {
    testWidgets('the summary counts match the result rows', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(const LabReadingScreen()));

      // Four results: two normal, one low, one needs follow-up.
      expect(
        find.text('4 تحاليل: 2 داخل المدى الطبيعي · 1 منخفض · 1 يحتاج متابعة.'),
        findsOneWidget,
      );
      expect(find.text('يحتاج متابعة'), findsOneWidget);
      expect(find.text('منخفض'), findsOneWidget);
      expect(find.text('طبيعي'), findsNWidgets(2));
      expect(find.text('سكر صائم · 104 ملغ/دسل'), findsOneWidget);
      expect(find.text('فيتامين د · 22 نانوغرام/مل'), findsOneWidget);
      expect(find.text('كوليسترول كلي · 172 ملغ/دسل'), findsOneWidget);
      expect(find.text('هيموغلوبين · 14.2 غ/دسل'), findsOneWidget);
    });

    testWidgets('shows the header, the two input modes and the next steps', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(const LabReadingScreen()));

      expect(find.text('قراءة التحاليل'), findsOneWidget);
      expect(find.text('ارفع صورة أو اكتب الأرقام'), findsOneWidget);
      expect(find.text('رفع ملف'), findsOneWidget);
      expect(find.text('كتابة الأرقام'), findsOneWidget);
      expect(find.text('تحاليل-نوفمبر.pdf'), findsOneWidget);
      expect(find.text('اقرأ النتيجة'), findsOneWidget);
      expect(find.text('يُقرأ النص ولا تُحفظ الصورة.'), findsOneWidget);
      expect(find.text('الخطوات الجاية'), findsOneWidget);
    });

    testWidgets('empty state replaces the result sheet', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(const LabReadingScreen(state: HealthLoadState.empty)),
      );

      expect(find.text('لم تُقرأ نتيجة بعد.'), findsOneWidget);
      expect(find.text('سكر صائم · 104 ملغ/دسل'), findsNothing);
    });
  });

  group('measurements', () {
    testWidgets('shows the form and the last readings', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(const MeasurementsScreen()));

      expect(find.text('متابعة القياسات'), findsOneWidget);
      expect(find.text('ضغط، سكر، وزن'), findsOneWidget);
      expect(find.text('تسجيل اليوم ناقص'), findsOneWidget);
      expect(find.text('ضغط'), findsOneWidget);
      expect(find.text('سكر'), findsOneWidget);
      expect(find.text('وزن'), findsOneWidget);
      expect(find.text('حفظ القياس'), findsOneWidget);
      expect(find.text('اقرأ الاتجاه'), findsOneWidget);
      expect(find.text('ضغط الدم · 120/80'), findsOneWidget);
      expect(find.text('سكر صائم · 96'), findsOneWidget);
      expect(find.text('ضغط الدم · 132/85'), findsOneWidget);
      expect(find.text('الوزن · 78.4 كجم'), findsOneWidget);
      expect(find.text('مرحلة أولى'), findsOneWidget);
    });

    testWidgets('empty and error states', (WidgetTester tester) async {
      await tester.pumpWidget(
        _app(const MeasurementsScreen(state: HealthLoadState.empty)),
      );
      expect(find.text('لا توجد قياسات مسجلة بعد.'), findsOneWidget);
      expect(find.text('ضغط الدم · 120/80'), findsNothing);

      await tester.pumpWidget(
        _app(const MeasurementsScreen(state: HealthLoadState.error)),
      );
      expect(find.text('تعذّر تحميل البيانات.'), findsOneWidget);
      expect(find.text('حاول مرة أخرى'), findsOneWidget);
    });
  });

  group('medical history', () {
    testWidgets('shows the four groups and their items', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(const MedicalHistoryScreen()));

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

    testWidgets('empty state hides the groups', (WidgetTester tester) async {
      await tester.pumpWidget(
        _app(const MedicalHistoryScreen(state: HealthLoadState.empty)),
      );
      expect(find.text('لم تُضف عناصر بعد.'), findsOneWidget);
      expect(find.text('البنسلين'), findsNothing);
    });
  });

  group('medication reminders', () {
    testWidgets('shows the form and the three medications', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(const MedicationRemindersScreen()));

      expect(find.text('تذكير الأدوية'), findsOneWidget);
      expect(find.text('3 أدوية · تذكير لكل جرعة'), findsOneWidget);
      expect(find.text('8:00 ص'), findsOneWidget);
      expect(find.text('8:00 م'), findsOneWidget);
      expect(find.text('إضافة موعد'), findsOneWidget);
      expect(find.text('فيتامين د 1000'), findsNWidgets(2));
      expect(find.text('ميتفورمين 500'), findsOneWidget);
      expect(find.text('أوميغا 3'), findsOneWidget);
    });

    testWidgets('empty state', (WidgetTester tester) async {
      await tester.pumpWidget(
        _app(const MedicationRemindersScreen(state: HealthLoadState.empty)),
      );
      expect(find.text('لم تُضف أدوية بعد.'), findsOneWidget);
      expect(find.text('ميتفورمين 500'), findsNothing);
    });
  });

  group('drug guide', () {
    testWidgets('shows the search box, the topics and the disclaimer', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(const DrugGuideScreen()));

      expect(find.text('دليل الدواء'), findsOneWidget);
      expect(find.text('اكتب العرض الذي تشكو منه'), findsOneWidget);
      expect(find.text('اكتب عرضك، مثال: صداع'), findsOneWidget);
      expect(find.text('اعرض الخيارات'), findsOneWidget);
      expect(find.text('مواضيع جاهزة'), findsOneWidget);
      for (final String topic in <String>[
        'زكام',
        'صداع',
        'مغص',
        'حساسية',
        'ألم ظهر',
        'ألم أعصاب',
        'فيتامين C',
        'مزيد من المواضيع',
      ]) {
        expect(find.text(topic), findsOneWidget, reason: 'missing $topic');
      }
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
      'health tab': const HealthHomeScreen(),
      'labs': const LabReadingScreen(),
      'measurements': const MeasurementsScreen(),
      'history': const MedicalHistoryScreen(),
      'medications': const MedicationRemindersScreen(),
      'drug guide': const DrugGuideScreen(),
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
        _app(const MeasurementsScreen(), palette: AppPalette.dark),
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
        _app(const HealthHomeScreen(), palette: AppPalette.dark),
      );

      final Text title = tester.widget<Text>(find.text('صحة'));
      expect(title.style?.color, AppPalette.dark.text);
    });
  });
}
