import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/screens/home/home_screen.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/steps/steps_controller.dart';
import 'package:healthylife/services/steps/steps_service.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';

import 'support/fake_steps_service.dart';

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('ar'),
  localizationsDelegates: const <LocalizationsDelegate<Object>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  home: child,
);

Future<void> _pump(WidgetTester tester, FakeStepsService service) async {
  await tester.pumpWidget(
    _app(HomeScreen(stepsController: StepsController(service: service))),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
  });

  testWidgets('the card shows the steps read from the device', (
    WidgetTester tester,
  ) async {
    await _pump(tester, FakeStepsService(steps: 7432));

    expect(find.text('1,234'), findsNothing);
    expect(find.text('7,432'), findsWidgets);
    expect(find.textContaining('من 10,000 خطوة'), findsOneWidget);
    expect(find.textContaining('صلاحية'), findsNothing);
  });

  testWidgets('a refused permission explains itself and offers settings', (
    WidgetTester tester,
  ) async {
    await _pump(tester, FakeStepsService(permission: StepsPermission.denied));

    expect(
      find.textContaining('الخطوات تحتاج صلاحية صحة الجهاز'),
      findsOneWidget,
    );
    expect(find.text('افتح الإعدادات'), findsOneWidget);
  });

  testWidgets('a device with no health store shows no steps card at all', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      FakeStepsService(availabilityAnswer: StepsAvailability.unsupported),
    );

    expect(find.text('تقدم الخطوات'), findsNothing);
    expect(find.textContaining('لا يدعم قراءة الخطوات'), findsNothing);
    expect(find.text('افتح الإعدادات'), findsNothing);
  });

  testWidgets('an outdated Health Connect asks for an update, not a settings trip', (
    WidgetTester tester,
  ) async {
    final FakeStepsService service = FakeStepsService(
      availabilityAnswer: StepsAvailability.updateRequired,
    );
    await _pump(tester, service);

    expect(
      find.textContaining('Health Connect يحتاج إلى تحديث'),
      findsOneWidget,
    );
    expect(find.textContaining('لا يدعم قراءة الخطوات'), findsNothing);

    await tester.tap(find.text('حدّث Health Connect'));
    await tester.pumpAndSettle();

    expect(service.settingsOpened, 1);
  });

  testWidgets('a granted permission with no readings says there is no data', (
    WidgetTester tester,
  ) async {
    await _pump(tester, FakeStepsService(steps: null));

    expect(find.textContaining('لا توجد بيانات خطوات'), findsOneWidget);
    expect(find.text('افتح الإعدادات'), findsNothing);
  });

  testWidgets('tapping the card asks for the health permission again', (
    WidgetTester tester,
  ) async {
    final FakeStepsService service = FakeStepsService(
      permission: StepsPermission.denied,
    );
    await _pump(tester, service);
    expect(service.requestCount, 1);

    await tester.tap(find.text('تقدم الخطوات'));
    await tester.pumpAndSettle();

    expect(service.requestCount, 2);
  });
}
