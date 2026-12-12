import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/models/daily_plan.dart';
import 'package:healthylife/models/nutrition_models.dart';
import 'package:healthylife/models/water_entry.dart';
import 'package:healthylife/screens/coach/daily_plan_screen.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_daily_plan_repository.dart';
import 'package:healthylife/services/daily_plan_repository.dart';
import 'package:healthylife/services/nutrition_repository.dart';
import 'package:healthylife/services/profile_data_store.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:healthylife/services/water_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const ApiConfig _config = ApiConfig(
  baseUrl: 'https://api.test',
  requestTimeout: Duration(milliseconds: 500),
);

ApiDailyPlanRepository _repository(MockClientHandler handler) =>
    ApiDailyPlanRepository(
      client: ApiClient(
        config: _config,
        readAccessToken: () async => 'token-123',
        httpClient: MockClient(handler),
      ),
    );

http.Response _json(Object? body, {int status = 200}) => http.Response(
  jsonEncode(body),
  status,
  headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
);

class _FakePlan implements DailyPlanRepository {
  _FakePlan({this.answer, this.error});

  final DailyPlan? answer;
  final Object? error;
  DailyPlanInput? lastInput;

  @override
  Future<DailyPlan> plan(DailyPlanInput input) async {
    lastInput = input;
    if (error != null) throw error!;
    return answer ?? const DailyPlan(day: '2026-12-13', hasLog: false);
  }
}

class _FakeNutrition implements NutritionRepository {
  @override
  Future<List<NutritionLogEntry>> getEntriesForDate(DateTime date) async =>
      <NutritionLogEntry>[
        NutritionLogEntry(
          id: '1',
          foodNameSnapshot: 'Koshari',
          mealId: 'lunch',
          date: date,
          loggedAt: date,
          servingLabelSnapshot: 'plate',
          servingGrams: 350,
          quantity: 1,
          nutrientsSnapshot: const NutritionValues(
            caloriesKcal: 555,
            proteinG: 18,
            carbsG: 90,
            fatG: 12,
          ),
        ),
      ];

  @override
  noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _FakeWater implements WaterRepository {
  @override
  Future<List<WaterEntry>> getEntries() async => <WaterEntry>[
    WaterEntry(id: 'w1', amountMl: 500, dateTime: DateTime.now()),
  ];

  @override
  Future<int?> getDailyGoalMlFor(DateTime date) async => 2300;

  @override
  noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

Widget _app(Widget child, {Locale locale = const Locale('en')}) {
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

/// A profile with everything the plan needs.
Future<void> _completeProfile() => ProfileDataStore.save(
  const ProfileData(
    fullName: 'Ahmed Abouzeid',
    phoneNumber: '+201013540817',
    emailAddress: 'a@b.com',
    dateOfBirth: '2004-05-06',
    heightCm: 178,
    currentWeightKg: 78,
    gender: 'male',
    activityLevel: 'moderate',
    goal: 'lose',
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    AppPalette.current = AppPalette.light;
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
  });

  group('the daily plan call', () {
    test('sends the profile, the goal and the day log, and reads the answer',
        () async {
      late http.Request seen;
      final ApiDailyPlanRepository repository = _repository((
        http.Request request,
      ) async {
        seen = request;
        return _json(<String, Object?>{
          'day': '2026-12-13',
          'has_log': true,
          'logged': <String, Object?>{
            'kcal': 555,
            'protein_g': 18,
            'carbs_g': 90,
            'fat_g': 12,
            'water_ml': 500,
            'meals': 1,
          },
          'targets': <String, Object?>{
            'target_kcal': 2100,
            'protein_g': 130,
            'carbs_g': 210,
            'fat_g': 70,
            'fiber_g': 30,
            'bmi': 23.4,
            'bmi_category': 'normal',
          },
          'remaining': <String, Object?>{
            'kcal': 1545,
            'protein_g': 112,
            'carbs_g': 120,
            'fat_g': 58,
            'water_ml': 1800,
          },
          'suggestion': <String, Object?>{
            'dish_id': 'chicken_rice',
            'name_en': 'Chicken and rice',
            'name_ar': 'فراخ ورز',
            'grams': 300,
            'reason_en': 'Fills the protein gap',
            'reason_ar': 'يسد فرق البروتين',
          },
          'message_en': '1545 kcal and 112 g protein are left.',
          'message_ar': 'فاضل لك 1545 سعرة و112 جم بروتين.',
          'disclaimer': 'An estimate, not medical advice.',
        });
      });

      final DailyPlan plan = await repository.plan(
        const DailyPlanInput(
          weightKg: 78,
          heightCm: 178,
          ageYears: 22,
          sex: 'male',
          activityLevel: 'moderate',
          goal: 'lose',
          waterTargetMl: 2300,
          loggedKcal: 555,
          loggedProteinG: 18,
          loggedCarbsG: 90,
          loggedFatG: 12,
          loggedWaterMl: 500,
          loggedMeals: 1,
          day: '2026-12-13',
        ),
      );

      expect(seen.url.path, '/api/ai/v1/daily-plan');
      final Map<String, dynamic> body =
          jsonDecode(seen.body) as Map<String, dynamic>;
      expect(body['weight_kg'], 78.0);
      expect(body['activity_level'], 'moderate');
      expect(body['goal'], 'lose');
      expect(body['water_target_ml'], 2300.0);
      expect(body['day'], '2026-12-13');
      expect((body['logged'] as Map<String, dynamic>)['meals'], 1);

      expect(plan.hasLog, isTrue);
      expect(plan.targetKcal, 2100);
      expect(plan.remainingKcal, 1545);
      expect(plan.remainingWaterMl, 1800);
      expect(plan.hasSuggestion, isTrue);
      expect(plan.suggestionName(arabic: true), 'فراخ ورز');
      expect(plan.suggestionName(arabic: false), 'Chicken and rice');
    });

    test('an empty day keeps the gap empty', () async {
      final ApiDailyPlanRepository repository = _repository((
        http.Request request,
      ) async => _json(<String, Object?>{
        'day': '2026-12-13',
        'has_log': false,
        'remaining': null,
        'suggestion': null,
        'message_en': 'Nothing is logged today yet.',
      }));

      final DailyPlan plan = await repository.plan(
        const DailyPlanInput(
          weightKg: 78,
          heightCm: 178,
          ageYears: 22,
          sex: 'male',
          activityLevel: 'moderate',
          goal: 'lose',
        ),
      );

      expect(plan.hasLog, isFalse);
      expect(plan.remainingKcal, isNull);
      expect(plan.hasSuggestion, isFalse);
    });
  });

  group('the plan screen', () {
    testWidgets('shows the message, the targets, the gap and the dish', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await _completeProfile();
      final _FakePlan repository = _FakePlan(
        answer: const DailyPlan(
          day: '2026-12-13',
          hasLog: true,
          targetKcal: 2100,
          targetProteinG: 130,
          remainingKcal: 1545,
          remainingProteinG: 112,
          remainingWaterMl: 1800,
          suggestionNameEn: 'Chicken and rice',
          suggestionNameAr: 'فراخ ورز',
          suggestionGrams: 300,
          suggestionReasonEn: 'Fills the protein gap',
          messageEn: '1545 kcal and 112 g protein are left.',
          disclaimer: 'An estimate, not medical advice.',
        ),
      );

      await tester.pumpWidget(
        _app(
          DailyPlanScreen(
            repository: repository,
            nutritionRepository: _FakeNutrition(),
            waterRepository: _FakeWater(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1545 kcal and 112 g protein are left.'), findsOneWidget);
      expect(find.text('Your targets'), findsOneWidget);
      expect(find.text('What is left'), findsOneWidget);
      expect(find.text('Chicken and rice · 300 g'), findsOneWidget);
      expect(find.text('Fills the protein gap'), findsOneWidget);
      expect(find.text('An estimate, not medical advice.'), findsOneWidget);
    });

    testWidgets('the log it sends is the day it has', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await _completeProfile();
      final _FakePlan repository = _FakePlan();
      await tester.pumpWidget(
        _app(
          DailyPlanScreen(
            repository: repository,
            nutritionRepository: _FakeNutrition(),
            waterRepository: _FakeWater(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final DailyPlanInput input = repository.lastInput!;
      expect(input.loggedKcal, 555);
      expect(input.loggedProteinG, 18);
      expect(input.loggedWaterMl, 500);
      expect(input.loggedMeals, 1);
      expect(input.waterTargetMl, 2300);
    });

    testWidgets('an empty day says so and draws no numbers', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await _completeProfile();
      await tester.pumpWidget(
        _app(
          DailyPlanScreen(
            repository: _FakePlan(
              answer: const DailyPlan(
                day: '2026-12-13',
                hasLog: false,
                messageEn: 'Nothing is logged today yet.',
              ),
            ),
            nutritionRepository: _FakeNutrition(),
            waterRepository: _FakeWater(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nothing is logged today yet.'), findsOneWidget);
      expect(find.text('Your targets'), findsNothing);
      expect(find.text('What is left'), findsNothing);
    });

    testWidgets('a failure offers a retry', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await _completeProfile();
      await tester.pumpWidget(
        _app(
          DailyPlanScreen(
            repository: _FakePlan(error: Exception('offline')),
            nutritionRepository: _FakeNutrition(),
            waterRepository: _FakeWater(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('The plan did not load. Check the connection and try again.'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('Arabic shows the Arabic message and the Arabic dish', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await _completeProfile();
      await tester.pumpWidget(
        _app(
          DailyPlanScreen(
            repository: _FakePlan(
              answer: const DailyPlan(
                day: '2026-12-13',
                hasLog: true,
                targetKcal: 2100,
                remainingKcal: 1545,
                suggestionNameAr: 'فراخ ورز',
                suggestionNameEn: 'Chicken and rice',
                suggestionGrams: 300,
                messageAr: 'فاضل لك 1545 سعرة.',
              ),
            ),
            nutritionRepository: _FakeNutrition(),
            waterRepository: _FakeWater(),
          ),
          locale: const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('فاضل لك 1545 سعرة.'), findsOneWidget);
      expect(find.text('أهدافك'), findsOneWidget);
      expect(find.textContaining('فراخ ورز'), findsOneWidget);
    });
  });

  group('a profile that is not filled in', () {
    testWidgets('stops before the call and sends nothing', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      // The default test profile has no weight or height.
      final _FakePlan repository = _FakePlan();
      await tester.pumpWidget(
        _app(
          DailyPlanScreen(
            repository: repository,
            nutritionRepository: _FakeNutrition(),
            waterRepository: _FakeWater(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(repository.lastInput, isNull, reason: 'no call is made');
      expect(
        find.text(
          'Fill in your weight and height in the profile first, so the plan is '
          'built on your own numbers.',
        ),
        findsOneWidget,
      );
      expect(find.text('Open the profile'), findsOneWidget);
      expect(find.text('Your targets'), findsNothing);
      expect(find.text('What is left'), findsNothing);
    });
  });
}
