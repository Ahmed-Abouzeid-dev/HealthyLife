import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';

import 'package:healthylife/screens/coach/coach_chat_screen.dart';
import 'package:healthylife/screens/home/home_screen.dart';
import 'package:healthylife/screens/profile/notification_settings_screen.dart';
import 'package:healthylife/screens/notifications/notifications_inbox_screen.dart';
import 'package:healthylife/screens/health/health_home_screen.dart';

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: const <LocalizationsDelegate<Object>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  home: child,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
  });

  testWidgets(
    'a profile shortcut opens the real tab instead of a placeholder',
    (WidgetTester tester) async {
      await tester.pumpWidget(_app(const HomeScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.person_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text('My Profile'), findsOneWidget);

      await tester.tap(find.text('Sleep'));
      await tester.pumpAndSettle();

      expect(find.text('My Profile'), findsNothing);
      // Sleep lives inside the health tab now, so the shortcut lands there.
      expect(find.byType(HealthHomeScreen), findsOneWidget);
    },
  );

  testWidgets('the dashboard bell opens the notifications inbox', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(const HomeScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.byIcon(Icons.notifications_none_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(NotificationsInboxScreen), findsOneWidget);
    // The switches live in the profile settings, not behind the bell.
    expect(find.byType(NotificationSettingsScreen), findsNothing);
  });

  testWidgets('the start-analysis button opens the coach', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(const HomeScreen()));
    await tester.pumpAndSettle();

    // The card says what the coach is for, not only exercise.
    expect(find.text('AI Coach'), findsOneWidget);
    expect(
      find.text('Ask about anything: food, training, or your day'),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(
      find.text('Start Analysis'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Start Analysis'));
    await tester.pumpAndSettle();

    expect(find.byType(CoachChatScreen), findsOneWidget);
  });

  testWidgets('the health tab in the bottom bar opens the health sections', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(const HomeScreen()));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(BottomNavigationBar),
        matching: find.text('Health'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HealthHomeScreen), findsOneWidget);
    expect(find.text('Lab reading'), findsOneWidget);
    expect(find.text('Drug guide'), findsOneWidget);
  });

  testWidgets('the health card on the dashboard opens the same tab', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(const HomeScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('3 medications'));
    await tester.pumpAndSettle();

    expect(find.byType(HealthHomeScreen), findsOneWidget);
  });
}
