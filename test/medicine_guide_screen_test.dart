import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/models/medicine_guide.dart';
import 'package:healthylife/screens/health/health_screens.dart';
import 'package:healthylife/services/api/api_exception.dart';
import 'package:healthylife/services/medicine_guide_repository.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';

class _FakeGuide implements MedicineGuideRepository {
  _FakeGuide({
    this.result,
    this.topicsList = const <MedicineTopic>[],
    this.fails = false,
    this.error,
  });

  final MedicineGuideResult? result;
  final List<MedicineTopic> topicsList;
  final bool fails;
  final Object? error;
  int calls = 0;
  String lastQuery = '';
  String lastLang = '';

  @override
  Future<MedicineGuideResult> guide({
    required String query,
    required String lang,
  }) async {
    calls++;
    lastQuery = query;
    lastLang = lang;
    if (error != null) throw error!;
    if (fails) throw Exception('offline');
    return result ?? const MedicineGuideResult(status: 'no_match');
  }

  @override
  Future<List<MedicineTopic>> topics() async => topicsList;
}

const MedicineNeed _headache = MedicineNeed(
  id: 'headache',
  titleAr: 'صداع',
  titleEn: 'Headache',
  noteAr: 'ابدأ بالراحة والمية',
  noteEn: 'Start with rest and water',
  doctorIfAr: <String>['الصداع مستمر أكتر من 3 أيام'],
  doctorIfEn: <String>['The headache lasts more than 3 days'],
  options: <MedicineOption>[
    MedicineOption(
      genericAr: 'باراسيتامول',
      genericEn: 'Paracetamol',
      brands: <String>['Panadol'],
      formAr: 'أقراص',
      formEn: 'Tablets',
      usesAr: 'لتخفيف الألم',
      usesEn: 'For pain relief',
      cautionsAr: 'لا تتجاوز الجرعة المكتوبة',
      cautionsEn: 'Do not exceed the printed dose',
    ),
  ],
);

const MedicineGuideResult _ok = MedicineGuideResult(
  status: 'ok',
  match: 'exact',
  needs: <MedicineNeed>[_headache],
  safetyAr: 'الدليل لا يصف دواءً',
  safetyEn: 'The guide does not prescribe',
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

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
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

  testWidgets('the button waits for a symptom, then shows the options', (
    WidgetTester tester,
  ) async {
    _tall(tester);
    final _FakeGuide guide = _FakeGuide(result: _ok);
    await tester.pumpWidget(_app(DrugGuideScreen(repository: guide)));
    await tester.pumpAndSettle();

    final Finder button = find.text('اعرض الخيارات');
    expect(button, findsOneWidget);
    // Nothing typed yet: the button does not ask.
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(guide.calls, 0);

    await tester.enterText(find.byType(TextField).first, 'صداع');
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(guide.calls, 1);
    expect(guide.lastQuery, 'صداع');
    expect(guide.lastLang, 'ar');
    expect(find.text('صداع'), findsWidgets);
    expect(find.text('باراسيتامول'), findsOneWidget);
    expect(find.text('لتخفيف الألم'), findsOneWidget);
    expect(find.text('لا تتجاوز الجرعة المكتوبة'), findsOneWidget);
    expect(find.textContaining('Panadol'), findsOneWidget);
    expect(find.text('راجع الطبيب إذا'), findsOneWidget);
    expect(find.text('• الصداع مستمر أكتر من 3 أيام'), findsOneWidget);
    expect(find.text('الدليل لا يصف دواءً'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a topic chip asks with that topic', (WidgetTester tester) async {
    _tall(tester);
    final _FakeGuide guide = _FakeGuide(
      result: _ok,
      topicsList: const <MedicineTopic>[
        MedicineTopic(id: 'cold', titleAr: 'برد', titleEn: 'Cold'),
      ],
    );
    await tester.pumpWidget(_app(DrugGuideScreen(repository: guide)));
    await tester.pumpAndSettle();

    // The service topics replace the built-in chips.
    expect(find.text('برد'), findsOneWidget);
    await tester.tap(find.text('برد'));
    await tester.pumpAndSettle();

    expect(guide.calls, 1);
    expect(guide.lastQuery, 'برد');
  });

  testWidgets('a prescription question shows the referral message', (
    WidgetTester tester,
  ) async {
    _tall(tester);
    final _FakeGuide guide = _FakeGuide(
      result: const MedicineGuideResult(
        status: 'referral',
        referralAr: 'الحالة دي محتاجة طبيب',
        doctorAdviceAr: 'الطبيب يحدد الدوا',
      ),
    );
    await tester.pumpWidget(_app(DrugGuideScreen(repository: guide)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'مضاد حيوي');
    await tester.pumpAndSettle();
    await tester.tap(find.text('اعرض الخيارات'));
    await tester.pumpAndSettle();

    expect(find.text('الحالة دي محتاجة طبيب'), findsOneWidget);
    expect(find.text('باراسيتامول'), findsNothing);
  });

  testWidgets('no match keeps the screen and offers suggestions', (
    WidgetTester tester,
  ) async {
    _tall(tester);
    final _FakeGuide guide = _FakeGuide(
      result: const MedicineGuideResult(
        status: 'no_match',
        messageAr: 'مش لاقي الحالة دي',
        suggestions: <MedicineTopic>[
          MedicineTopic(id: 'cold', titleAr: 'برد', titleEn: 'Cold'),
        ],
      ),
    );
    await tester.pumpWidget(_app(DrugGuideScreen(repository: guide)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'حاجة غريبة');
    await tester.pumpAndSettle();
    await tester.tap(find.text('اعرض الخيارات'));
    await tester.pumpAndSettle();

    expect(find.text('مش لاقي الحالة دي'), findsOneWidget);
    expect(find.text('برد'), findsWidgets);
  });

  testWidgets('a failed ask says so and can be retried', (
    WidgetTester tester,
  ) async {
    _tall(tester);
    final _FakeGuide guide = _FakeGuide(fails: true);
    await tester.pumpWidget(_app(DrugGuideScreen(repository: guide)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'صداع');
    await tester.pumpAndSettle();
    await tester.tap(find.text('اعرض الخيارات'));
    await tester.pumpAndSettle();

    expect(
      find.text('الدليل لم يجب. تحقق من الاتصال وأعد المحاولة.'),
      findsOneWidget,
    );
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(guide.calls, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('English copy follows the locale', (WidgetTester tester) async {
    _tall(tester);
    final _FakeGuide guide = _FakeGuide(result: _ok);
    await tester.pumpWidget(
      _app(DrugGuideScreen(repository: guide), locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'headache');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show options'));
    await tester.pumpAndSettle();

    expect(guide.lastLang, 'en');
    expect(find.text('Paracetamol'), findsOneWidget);
    expect(find.text('For pain relief'), findsOneWidget);
    expect(find.text('See a doctor if'), findsOneWidget);
    expect(find.text('The guide does not prescribe'), findsOneWidget);
  });

  testWidgets('the field takes focus and typed text, and the button unlocks', (
    WidgetTester tester,
  ) async {
    _tall(tester);
    final _FakeGuide guide = _FakeGuide(result: _ok);
    await tester.pumpWidget(_app(DrugGuideScreen(repository: guide)));
    await tester.pumpAndSettle();

    final Finder field = find.byType(TextField);
    expect(field, findsOneWidget);
    final TextField widget = tester.widget<TextField>(field);
    expect(widget.readOnly, isFalse);
    expect(widget.enabled, isNot(false));
    expect(widget.controller, isNotNull);

    ElevatedButton button() =>
        tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(button().onPressed, isNull, reason: 'the button starts locked');

    // Tap like a thumb would, then type on the platform keyboard.
    await tester.tap(field);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    expect(
      tester.widget<TextField>(field).focusNode?.hasFocus ?? true,
      isTrue,
    );

    tester.testTextInput.enterText('صداع');
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(field).controller?.text,
      'صداع',
      reason: 'the text reached the controller',
    );
    expect(button().onPressed, isNotNull, reason: 'two letters unlock it');

    // One letter is still too short for the guide.
    tester.testTextInput.enterText('ص');
    await tester.pumpAndSettle();
    expect(button().onPressed, isNull);
  });

  testWidgets('an expired session says so instead of spinning', (
    WidgetTester tester,
  ) async {
    _tall(tester);
    final _FakeGuide guide = _FakeGuide(
      error: ApiException(failure: ApiFailure.unauthorized, statusCode: 401),
    );
    await tester.pumpWidget(_app(DrugGuideScreen(repository: guide)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'صداع');
    await tester.pumpAndSettle();
    await tester.tap(find.text('اعرض الخيارات'));
    await tester.pumpAndSettle();

    expect(
      find.text('انتهت الجلسة. سجّل الدخول من جديد وسيجيب الدليل.'),
      findsOneWidget,
    );
    expect(find.text('إعادة المحاولة'), findsOneWidget);
  });

  testWidgets('a dead network says so, not the session line', (
    WidgetTester tester,
  ) async {
    _tall(tester);
    final _FakeGuide guide = _FakeGuide(
      error: ApiException(failure: ApiFailure.network),
    );
    await tester.pumpWidget(_app(DrugGuideScreen(repository: guide)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'صداع');
    await tester.pumpAndSettle();
    await tester.tap(find.text('اعرض الخيارات'));
    await tester.pumpAndSettle();

    expect(
      find.text('لا يوجد اتصال بالسيرفر. تحقق من الشبكة وأعد المحاولة.'),
      findsOneWidget,
    );
  });
}
