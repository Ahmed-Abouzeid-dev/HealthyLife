import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/models/vitals.dart';
import 'package:healthylife/models/vitals_assessment.dart';
import 'package:healthylife/screens/health/health_screens.dart';
import 'package:healthylife/services/local_blood_pressure_repository.dart';
import 'package:healthylife/services/local_blood_sugar_repository.dart';
import 'package:healthylife/services/local_weight_repository.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:healthylife/services/vitals_analyzer.dart';

/// A reading the screen hands to the analyzer, and what it answers.
class _FakeAnalyzer implements VitalsAnalyzer {
  _FakeAnalyzer({this.result, this.fails = false});

  final VitalsAssessment? result;
  final bool fails;
  int calls = 0;
  List<VitalReadingInput> lastReadings = <VitalReadingInput>[];
  String lastLang = '';

  @override
  Future<VitalsAssessment> analyze({
    required List<VitalReadingInput> readings,
    required String lang,
    int? heightCm,
    String? goal,
  }) async {
    calls++;
    lastReadings = readings;
    lastLang = lang;
    if (fails) throw Exception('offline');
    return result ??
        VitalsAssessment.fromJson(<String, dynamic>{'status': 'empty'});
  }
}

const VitalsAssessment _watch = VitalsAssessment(
  status: 'ok',
  headlineAr: 'ضغطك أعلى من المعدل قليلاً',
  headlineEn: 'Your pressure is slightly above range',
  attentionAr: <String>['قلل الملح في الأكل', 'قس الضغط أسبوعياً'],
  attentionEn: <String>['Cut down on salt', 'Measure again weekly'],
  categoryKey: 'elevated',
  categoryAr: 'مرتفع قليلاً',
  categoryEn: 'Slightly high',
  severity: 'watch',
  summaryAr: 'قراءة واحدة فوق المعدل',
  summaryEn: 'One reading above range',
);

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

Future<void> _seed() async {
  final LocalBloodPressureRepository pressure = LocalBloodPressureRepository();
  await pressure.addReading(
    systolic: 138,
    diastolic: 88,
    pulse: 76,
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
}

/// The measurements screen is long; give the test a tall phone so the
/// reading rows and the trend button are both on screen.
void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Widget _screen(VitalsAnalyzer analyzer) => MeasurementsScreen(
  pressureRepository: LocalBloodPressureRepository(),
  sugarRepository: LocalBloodSugarRepository(),
  weightRepository: LocalWeightRepository(),
  analyzer: analyzer,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AppPalette.current = AppPalette.light;
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
  });

  testWidgets('tapping a reading shows its category and advice', (
    WidgetTester tester,
  ) async {
    await _seed();
    _tall(tester);
    final _FakeAnalyzer analyzer = _FakeAnalyzer(result: _watch);

    await tester.pumpWidget(_app(_screen(analyzer)));
    await tester.pumpAndSettle();

    expect(find.text('تفسير القراءة'), findsNothing);

    await tester.tap(find.byIcon(Icons.favorite_rounded).first);
    await tester.pumpAndSettle();

    expect(analyzer.calls, 1);
    expect(analyzer.lastLang, 'ar');
    expect(analyzer.lastReadings, hasLength(1));
    expect(analyzer.lastReadings.first.kind, 'blood_pressure');
    expect(analyzer.lastReadings.first.systolic, 138);

    expect(find.text('تفسير القراءة'), findsOneWidget);
    // The row badge says the same thing, so the category shows twice.
    expect(find.text('مرتفع قليلاً'), findsWidgets);
    expect(find.text('ضغطك أعلى من المعدل قليلاً'), findsOneWidget);
    expect(find.text('قلل الملح في الأكل'), findsOneWidget);
    expect(find.text('قس الضغط أسبوعياً'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a sugar row sends its context', (
    WidgetTester tester,
  ) async {
    await _seed();
    _tall(tester);
    final _FakeAnalyzer analyzer = _FakeAnalyzer(result: _watch);

    await tester.pumpWidget(_app(_screen(analyzer)));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.water_drop_rounded).first);
    await tester.pumpAndSettle();

    expect(analyzer.lastReadings.first.kind, 'blood_sugar');
    expect(analyzer.lastReadings.first.context, 'fasting');
  });

  testWidgets('a failed read leaves the screen working and says so', (
    WidgetTester tester,
  ) async {
    await _seed();
    _tall(tester);
    final _FakeAnalyzer analyzer = _FakeAnalyzer(fails: true);

    await tester.pumpWidget(_app(_screen(analyzer)));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.favorite_rounded).first);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'تعذّر تفسير هذا القياس. القياس محفوظ ولم يتغير شيء آخر.',
      ),
      findsOneWidget,
    );
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    expect(find.text('حفظ القياس'), findsOneWidget);
    expect(find.text('اقرأ الاتجاه'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the retry button asks again', (WidgetTester tester) async {
    await _seed();
    _tall(tester);
    final _FakeAnalyzer analyzer = _FakeAnalyzer(fails: true);

    await tester.pumpWidget(_app(_screen(analyzer)));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.favorite_rounded).first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();

    expect(analyzer.calls, 2);
  });

  testWidgets('read trend sends the recent history and draws the answer', (
    WidgetTester tester,
  ) async {
    await _seed();
    _tall(tester);
    final _FakeAnalyzer analyzer = _FakeAnalyzer(result: _watch);

    await tester.pumpWidget(_app(_screen(analyzer)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('اقرأ الاتجاه'));
    await tester.pumpAndSettle();

    expect(analyzer.calls, 1);
    expect(analyzer.lastReadings.length, greaterThan(1));
    expect(find.text('ضغطك أعلى من المعدل قليلاً'), findsOneWidget);
  });

  testWidgets('the crisis warning shows in red copy', (
    WidgetTester tester,
  ) async {
    await _seed();
    _tall(tester);
    final _FakeAnalyzer analyzer = _FakeAnalyzer(
      result: const VitalsAssessment(
        status: 'ok',
        headlineAr: 'ضغط مرتفع جداً',
        categoryAr: 'مرتفع جداً',
        severity: 'critical',
        needsDoctorNow: true,
      ),
    );

    await tester.pumpWidget(_app(_screen(analyzer)));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.favorite_rounded).first);
    await tester.pumpAndSettle();

    expect(
      find.text('هذا القياس يستدعي مراجعة طبيب الآن. يرجى التوجه للرعاية الطبية.'),
      findsOneWidget,
    );
  });

  testWidgets('English copy follows the locale', (WidgetTester tester) async {
    await _seed();
    _tall(tester);
    final _FakeAnalyzer analyzer = _FakeAnalyzer(result: _watch);

    await tester.pumpWidget(
      _app(_screen(analyzer), locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.favorite_rounded).first);
    await tester.pumpAndSettle();

    expect(analyzer.lastLang, 'en');
    expect(find.text('Reading interpretation'), findsOneWidget);
    expect(find.text('Slightly high'), findsWidgets);
    expect(find.text('Cut down on salt'), findsOneWidget);
  });
}
