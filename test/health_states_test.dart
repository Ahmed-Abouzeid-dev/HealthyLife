import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/screens/health/health_home_screen.dart';
import 'package:healthylife/screens/health/health_screens.dart';

/// The load states and the two languages of the Health tab. Every screen
/// reads its copy through `tr`, so the same widgets have to show Arabic in an
/// Arabic app and English in an English one, and the layout has to follow the
/// direction of the language.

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
  testWidgets('the empty states read Arabic in an Arabic app', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(const MeasurementsScreen(state: HealthLoadState.empty)),
    );
    expect(find.text('لا توجد قياسات مسجلة بعد.'), findsOneWidget);

    await tester.pumpWidget(
      _app(const LabReadingScreen(state: HealthLoadState.empty)),
    );
    expect(find.text('لم تُقرأ نتيجة بعد.'), findsOneWidget);
  });

  testWidgets('the empty states read English in an English app', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const MeasurementsScreen(state: HealthLoadState.empty),
        locale: const Locale('en'),
      ),
    );
    expect(find.text('No measurements logged yet.'), findsOneWidget);

    await tester.pumpWidget(
      _app(
        const LabReadingScreen(state: HealthLoadState.empty),
        locale: const Locale('en'),
      ),
    );
    expect(find.text('No result has been read yet.'), findsOneWidget);
  });

  testWidgets('the error state offers a retry in both languages', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(const MeasurementsScreen(state: HealthLoadState.error)),
    );
    expect(find.text('تعذّر تحميل البيانات.'), findsOneWidget);
    expect(find.text('حاول مرة أخرى'), findsOneWidget);

    await tester.pumpWidget(
      _app(
        const MeasurementsScreen(state: HealthLoadState.error),
        locale: const Locale('en'),
      ),
    );
    expect(find.text('Could not load the data.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('the loading state shows a spinner in both languages', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(const LabReadingScreen(state: HealthLoadState.loading)),
    );
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    expect(find.text('جارٍ التحميل…'), findsOneWidget);

    await tester.pumpWidget(
      _app(
        const LabReadingScreen(state: HealthLoadState.loading),
        locale: const Locale('en'),
      ),
    );
    expect(find.text('Loading…'), findsOneWidget);
  });

  testWidgets('the sections list is Arabic and right to left, English and '
      'left to right', (WidgetTester tester) async {
    await tester.pumpWidget(_app(HealthHomeScreen()));
    await tester.pumpAndSettle();
    expect(find.text('صحة'), findsOneWidget);
    expect(find.text('قراءة التحاليل'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('صحة'))),
      TextDirection.rtl,
    );

    await tester.pumpWidget(
      _app(HealthHomeScreen(), locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Health'), findsOneWidget);
    expect(find.text('Lab reading'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('Health'))),
      TextDirection.ltr,
    );
  });

  testWidgets('no Arabic copy is left on an English screen', (
    WidgetTester tester,
  ) async {
    for (final Widget screen in <Widget>[
      LabReadingScreen(),
      MeasurementsScreen(),
      MedicalHistoryScreen(),
      MedicationRemindersScreen(),
      DrugGuideScreen(),
    ]) {
      await tester.pumpWidget(_app(screen, locale: const Locale('en')));
      // The screens load from the store on first frame; pump a few frames
      // instead of settling, because the loading spinner never goes quiet.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final Iterable<String> arabic = tester
          .widgetList<Text>(find.byType(Text))
          .map((Text text) => text.data ?? '')
          .where((String value) => RegExp(r'[\u0600-\u06FF]').hasMatch(value));
      expect(arabic, isEmpty, reason: 'Arabic copy on ${screen.runtimeType}');
    }
  });
}
