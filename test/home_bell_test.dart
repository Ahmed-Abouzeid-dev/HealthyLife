import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/models/app_notification.dart';
import 'package:healthylife/screens/home/home_screen.dart';
import 'package:healthylife/screens/notifications/notifications_inbox_screen.dart';
import 'package:healthylife/services/notifications/notification_repository.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:healthylife/widgets/notification_bell.dart';

/// The bell on the dashboard opens the inbox, and its badge is the same count
/// the nutrition tab shows: one request on load, and one more after the inbox
/// closes.

AppNotification _notification(int id) => AppNotification(
  id: id,
  type: 'Water',
  title: 'مبروك!',
  message: 'حققت هدف المياه النهاردة، كمّل كده!',
  titleEn: 'Congratulations!',
  messageEn: 'You hit your water goal today. Keep it up!',
  isRead: false,
  createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
);

class _FakeNotifications implements NotificationRepository {
  _FakeNotifications(this.items);

  List<AppNotification> items;
  int unreadCalls = 0;

  @override
  Future<List<AppNotification>> fetch() async =>
      List<AppNotification>.of(items);

  @override
  Future<int> unreadCount() async {
    unreadCalls++;
    return items.where((AppNotification item) => !item.isRead).length;
  }

  @override
  Future<void> markRead(int id) async {
    items = <AppNotification>[
      for (final AppNotification item in items)
        if (item.id == id) item.copyWith(isRead: true) else item,
    ];
  }
}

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

Finder _badge(String count) => find.descendant(
  of: find.byType(NotificationBellButton),
  matching: find.text(count),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
  });

  testWidgets('the dashboard bell opens the notifications inbox', (
    WidgetTester tester,
  ) async {
    final _FakeNotifications notifications = _FakeNotifications(
      <AppNotification>[_notification(1), _notification(2), _notification(3)],
    );

    await tester.pumpWidget(
      _app(HomeScreen(notifications: notifications)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(_badge('3'), findsOneWidget);

    await tester.tap(find.byType(NotificationBellButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(NotificationsInboxScreen), findsOneWidget);
  });

  testWidgets('the badge is plain when nothing is unread', (
    WidgetTester tester,
  ) async {
    final _FakeNotifications notifications = _FakeNotifications(
      <AppNotification>[],
    );

    await tester.pumpWidget(_app(HomeScreen(notifications: notifications)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(NotificationBellButton), findsOneWidget);
    expect(_badge('0'), findsNothing);
  });

  testWidgets('the badge follows the count after the inbox closes', (
    WidgetTester tester,
  ) async {
    final _FakeNotifications notifications = _FakeNotifications(
      <AppNotification>[_notification(1), _notification(2), _notification(3)],
    );

    await tester.pumpWidget(_app(HomeScreen(notifications: notifications)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(_badge('3'), findsOneWidget);

    await tester.tap(find.byType(NotificationBellButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // One of the three is read while the inbox is open.
    await notifications.markRead(1);
    expect(await notifications.unreadCount(), 2);

    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    expect(find.byType(NotificationsInboxScreen), findsNothing);
    expect(_badge('2'), findsOneWidget);
    expect(notifications.unreadCalls, greaterThanOrEqualTo(2));
  });
}
