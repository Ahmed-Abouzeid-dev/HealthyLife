import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/app/app_theme_mode.dart';
import 'package:healthylife/main.dart';
import 'package:healthylife/screens/health/health_home_screen.dart';
import 'package:healthylife/screens/nutrition/nutrition_plan_section.dart';
import 'package:healthylife/screens/sleep/sleep_ui.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:healthylife/widgets/notification_bell.dart';

/// Switching the mode has to repaint what is already on screen, not only the
/// screens opened afterwards. These screens draw from the palette without
/// asking the theme for it, which used to leave them in the old mode until the
/// person navigated away and back.

/// A host that follows the saved mode the way the app does, so a switch is the
/// same event the person triggers.
Widget _host(Widget child) => ValueListenableBuilder<ThemeMode>(
  valueListenable: AppThemeMode.current,
  builder: (BuildContext context, ThemeMode mode, Widget? _) {
    AppPalette.current = mode == ThemeMode.dark
        ? AppPalette.dark
        : AppPalette.light;
    return MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      home: Scaffold(body: child),
    );
  },
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
    AppThemeMode.current.value = ThemeMode.light;
    AppPalette.current = AppPalette.light;
  });

  Future<void> switchTo(WidgetTester tester, ThemeMode mode) async {
    await AppThemeMode.set(mode);
    await tester.pumpAndSettle();
  }

  testWidgets('a tab screen repaints when the mode changes', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const HealthyLifeApp(home: HealthHomeScreen()));
    await tester.pumpAndSettle();

    Color pageColor() =>
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor!;

    expect(pageColor(), AppPalette.light.background);

    await switchTo(tester, ThemeMode.dark);
    expect(pageColor(), AppPalette.dark.background);

    await switchTo(tester, ThemeMode.light);
    expect(pageColor(), AppPalette.light.background);
  });

  testWidgets('a card drawn from the palette repaints too', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_host(SleepHeroHeader(onBack: () {})));
    await tester.pumpAndSettle();

    Finder header() => find.byType(SleepHeroHeader);

    Color gradientStart() {
      final Container box = tester.widget<Container>(
        find.descendant(of: header(), matching: find.byType(Container)).first,
      );
      final BoxDecoration decoration = box.decoration! as BoxDecoration;
      return (decoration.gradient! as LinearGradient).colors.first;
    }

    expect(gradientStart(), AppPalette.light.primaryDark);

    await switchTo(tester, ThemeMode.dark);
    expect(gradientStart(), AppPalette.dark.primaryDark);
  });

  testWidgets('the unread badge repaints on a screen with its own bar', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_host(NotificationBellButton(unreadCount: 3, onPressed: () {})));
    await tester.pumpAndSettle();

    Color badgeColor() {
      final Container badge = tester.widget<Container>(
        find.descendant(
          of: find.byType(NotificationBellButton),
          matching: find.byType(Container),
        ),
      );
      return (badge.decoration! as BoxDecoration).color!;
    }

    expect(badgeColor(), AppPalette.light.red);
    await switchTo(tester, ThemeMode.dark);
    expect(badgeColor(), AppPalette.dark.red);
  });

  testWidgets('the nutrition tabs repaint', (WidgetTester tester) async {
    await tester.pumpWidget(_host(NutritionMealsTabs(index: 0, onChanged: (int _) {})));
    await tester.pumpAndSettle();

    Color trackColor() {
      final Container track = tester.widget<Container>(
        find.descendant(
          of: find.byType(NutritionMealsTabs),
          matching: find.byType(Container),
        ).first,
      );
      return (track.decoration! as BoxDecoration).color!;
    }

    expect(trackColor(), AppPalette.light.tintBlue);
    await switchTo(tester, ThemeMode.dark);
    expect(trackColor(), AppPalette.dark.tintBlue);
  });
}
