import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/screens/health/health_screens.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.of(AppPalette.light),
    home: Directionality(textDirection: TextDirection.rtl, child: child),
  );
}

void main() {
  setUp(() {
    AppPalette.current = AppPalette.light;
  });

  testWidgets('measurements shows the empty state', (WidgetTester tester) async {
    await tester.pumpWidget(
      _wrap(const MeasurementsScreen(state: HealthLoadState.empty)),
    );
    expect(find.text('لا توجد قياسات مسجلة بعد.'), findsOneWidget);
  });

  testWidgets('medications shows the empty state', (WidgetTester tester) async {
    await tester.pumpWidget(
      _wrap(const MedicationRemindersScreen(state: HealthLoadState.empty)),
    );
    expect(find.text('لم تُضف أدوية بعد.'), findsOneWidget);
  });

  testWidgets('labs shows the empty state', (WidgetTester tester) async {
    await tester.pumpWidget(
      _wrap(const LabReadingScreen(state: HealthLoadState.empty)),
    );
    expect(find.text('لم تُقرأ نتيجة بعد.'), findsOneWidget);
  });

  testWidgets('history shows the empty state', (WidgetTester tester) async {
    await tester.pumpWidget(
      _wrap(const MedicalHistoryScreen(state: HealthLoadState.empty)),
    );
    expect(find.text('لم تُضف عناصر بعد.'), findsOneWidget);
  });

  testWidgets('error state offers a retry', (WidgetTester tester) async {
    await tester.pumpWidget(
      _wrap(const MeasurementsScreen(state: HealthLoadState.error)),
    );
    expect(find.text('تعذّر تحميل البيانات.'), findsOneWidget);
    expect(find.text('حاول مرة أخرى'), findsOneWidget);
  });

  testWidgets('loading state shows a spinner', (WidgetTester tester) async {
    await tester.pumpWidget(
      _wrap(const LabReadingScreen(state: HealthLoadState.loading)),
    );
    expect(find.byType(CircularProgressIndicator), findsWidgets);
  });
}
