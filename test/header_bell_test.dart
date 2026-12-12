import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/models/app_notification.dart';
import 'package:healthylife/screens/notifications/notifications_inbox_screen.dart';
import 'package:healthylife/services/notifications/notification_bell_state.dart';
import 'package:healthylife/services/notifications/notification_repository.dart';
import 'package:healthylife/widgets/app_page_header.dart';
import 'package:healthylife/widgets/notification_bell.dart';

/// The bell lives in the shared top bar, so every screen shows it in the same
/// corner without wiring anything of its own. It follows the language: the
/// trailing edge is the right one in English and the left one in Arabic.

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
  _FakeNotifications({List<AppNotification>? items, this.failure})
    : items = items ?? <AppNotification>[];

  final List<AppNotification> items;
  final NotificationsFailure? failure;
  int countCalls = 0;

  @override
  Future<List<AppNotification>> fetch() async => List<AppNotification>.of(items);

  @override
  Future<int> unreadCount() async {
    countCalls++;
    if (failure != null) throw NotificationsUnavailable(failure!);
    return items.where((AppNotification item) => !item.isRead).length;
  }

  @override
  Future<void> markRead(int id) async {}
}

Widget _app(Widget child, {Locale locale = const Locale('ar')}) => MaterialApp(
  locale: locale,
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
    NotificationBellState.instance = NotificationBellState(
      repository: _FakeNotifications(),
    );
  });

  testWidgets('a header carries one bell, without the screen wiring it', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(const Scaffold(appBar: AppPageHeader(title: 'التغذية'))),
    );

    expect(find.byType(NotificationBellAction), findsOneWidget);
    expect(find.byType(NotificationBellButton), findsOneWidget);
  });

  testWidgets('the bell sits on the trailing edge, right in English', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const Scaffold(appBar: AppPageHeader(title: 'Nutrition')),
        locale: const Locale('en'),
      ),
    );

    final double bellCentre = tester
        .getCenter(find.byType(NotificationBellButton))
        .dx;
    final double screenCentre =
        tester.view.physicalSize.width / tester.view.devicePixelRatio / 2;
    expect(bellCentre, greaterThan(screenCentre));
  });

  testWidgets('the same bell sits on the left in Arabic', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(const Scaffold(appBar: AppPageHeader(title: 'التغذية'))),
    );

    final double bellCentre = tester
        .getCenter(find.byType(NotificationBellButton))
        .dx;
    final double screenCentre =
        tester.view.physicalSize.width / tester.view.devicePixelRatio / 2;
    expect(bellCentre, lessThan(screenCentre));
  });

  testWidgets('the bell is the last icon, after the screen\'s own actions', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Scaffold(
          appBar: AppPageHeader(
            title: 'Nutrition',
            actions: <Widget>[
              IconButton(
                tooltip: 'Weekly summary',
                onPressed: () {},
                icon: const Icon(Icons.insights_rounded),
              ),
            ],
          ),
        ),
        locale: const Locale('en'),
      ),
    );

    final double bellCentre = tester
        .getCenter(find.byType(NotificationBellButton))
        .dx;
    final double actionCentre = tester
        .getCenter(find.byIcon(Icons.insights_rounded))
        .dx;
    expect(bellCentre, greaterThan(actionCentre));
  });

  testWidgets('the badge is the shared count, and the bell opens the inbox', (
    WidgetTester tester,
  ) async {
    NotificationBellState.instance.repository = _FakeNotifications(
      items: <AppNotification>[
        _notification(1),
        _notification(2),
        _notification(3),
      ],
    );
    await NotificationBellState.instance.refresh();

    await tester.pumpWidget(
      _app(const Scaffold(appBar: AppPageHeader(title: 'التغذية'))),
    );
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(NotificationBellButton),
        matching: find.text('3'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byType(NotificationBellButton));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationsInboxScreen), findsOneWidget);
  });

  testWidgets('the inbox itself has no bell', (WidgetTester tester) async {
    await tester.pumpWidget(
      _app(NotificationsInboxScreen(repository: _FakeNotifications())),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NotificationBellAction), findsNothing);
  });

  testWidgets('a refused count keeps the number the bell already had', (
    WidgetTester tester,
  ) async {
    NotificationBellState.instance.repository = _FakeNotifications(
      items: <AppNotification>[_notification(1), _notification(2)],
    );
    await NotificationBellState.instance.refresh();
    expect(NotificationBellState.instance.unread.value, 2);

    NotificationBellState.instance.repository = _FakeNotifications(
      failure: NotificationsFailure.server,
    );
    await NotificationBellState.instance.refresh();

    expect(NotificationBellState.instance.unread.value, 2);
  });

  test('no screen draws a bell of its own', () {
    final List<String> offenders = <String>[];
    for (final FileSystemEntity entity in Directory('lib').listSync(
      recursive: true,
    )) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.path.endsWith('lib/widgets/notification_bell.dart')) continue;
      if (entity.readAsStringSync().contains('NotificationBellButton(')) {
        offenders.add(entity.path);
      }
    }
    expect(offenders, isEmpty);
  });
}
