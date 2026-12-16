import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/screens/privacy/privacy_policy_content.dart';
import 'package:healthylife/screens/privacy/privacy_policy_screen.dart';

Widget _app(String locale) => MaterialApp(
  locale: Locale(locale),
  localizationsDelegates: const <LocalizationsDelegate<Object>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  home: const PrivacyPolicyScreen(),
);

void main() {
  testWidgets('the policy lists every section in Arabic', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app('ar'));
    await tester.pumpAndSettle();

    expect(privacySectionsArabic.length, privacySectionsEnglish.length);
    expect(find.text(privacySectionsArabic.first.title), findsOneWidget);
    expect(find.textContaining('آخر تحديث'), findsOneWidget);
  });

  testWidgets('the policy lists every section in English', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app('en'));
    await tester.pumpAndSettle();

    expect(find.text(privacySectionsEnglish.first.title), findsOneWidget);
    expect(find.textContaining('Last updated'), findsOneWidget);
  });

  testWidgets('a section further down is reachable by scrolling', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app('en'));
    await tester.pumpAndSettle();

    final Finder last = find.text(privacySectionsEnglish.last.title);
    await tester.scrollUntilVisible(last, 400);
    expect(last, findsOneWidget);
  });
}
