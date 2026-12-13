import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/models/water_prediction.dart';
import 'package:healthylife/screens/water/water_prediction_card.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_water_prediction_repository.dart';
import 'package:healthylife/services/profile_data_store.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:healthylife/services/water_prediction_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const ApiConfig _config = ApiConfig(
  baseUrl: 'https://api.test',
  requestTimeout: Duration(milliseconds: 500),
);

ApiWaterPredictionRepository _repository(MockClientHandler handler) =>
    ApiWaterPredictionRepository(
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

class _FakePrediction implements WaterPredictionRepository {
  _FakePrediction({this.prediction, this.error});

  final WaterPrediction? prediction;
  final Object? error;
  WaterPredictionInput? lastInput;

  @override
  Future<WaterPrediction> predict(WaterPredictionInput input) async {
    lastInput = input;
    if (error != null) throw error!;
    return prediction ?? const WaterPrediction(status: 'ok', drinkingWaterL: 2.3);
  }
}

Future<void> _completeProfile() => ProfileDataStore.save(
  const ProfileData(
    fullName: 'Ahmed Abouzeid',
    phoneNumber: '+201013540817',
    emailAddress: 'a@b.com',
    dateOfBirth: '2004-05-06',
    heightCm: 178,
    currentWeightKg: 78,
    gender: 'male',
  ),
);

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
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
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

  group('the water target call', () {
    test('sends the body the service asks for and reads the answer', () async {
      late http.Request seen;
      final ApiWaterPredictionRepository repository = _repository((
        http.Request request,
      ) async {
        seen = request;
        return _json(<String, Object?>{
          'model': 'hydration_needs_model',
          'predicted_plain_water_intake_liters_day': 2.3,
          'total_water_target_liters_day': 2.9,
          'range_liters_day': <double>[2.0, 2.6],
          'target_meaning': 'Drinking-water target from EFSA/IOM.',
          'status': 'ok',
          'cautions': <String>[],
        });
      });

      final WaterPrediction prediction = await repository.predict(
        const WaterPredictionInput(
          weightKg: 78,
          ageYears: 22,
          sex: 'male',
          heightCm: 178,
        ),
      );

      expect(seen.url.path, '/api/ai/water/predict');
      expect(jsonDecode(seen.body), <String, Object?>{
        'weight_kg': 78.0,
        'age_years': 22,
        'sex': 'male',
        'height_cm': 178.0,
      });
      expect(prediction.drinkingWaterL, 2.3);
      expect(prediction.rangeLowL, 2.0);
      expect(prediction.rangeHighL, 2.6);
      expect(prediction.ok, isTrue);
    });

    test('a caution from the service is kept', () async {
      final ApiWaterPredictionRepository repository = _repository((
        http.Request request,
      ) async => _json(<String, Object?>{
        'predicted_plain_water_intake_liters_day': 1.8,
        'range_liters_day': <double>[1.5, 2.1],
        'status': 'caution',
        'cautions': <String>['Kidney disease changes the target; ask a doctor.'],
      }));

      final WaterPrediction prediction = await repository.predict(
        const WaterPredictionInput(weightKg: 78, ageYears: 22, sex: 'male'),
      );

      expect(prediction.ok, isFalse);
      expect(prediction.cautions.single, contains('Kidney disease'));
    });
  });

  group('the card in the water screen', () {
    testWidgets('shows the target and its range', (WidgetTester tester) async {
      await _completeProfile();
      final _FakePrediction repository = _FakePrediction(
        prediction: const WaterPrediction(
          status: 'ok',
          drinkingWaterL: 2.3,
          rangeLowL: 2.0,
          rangeHighL: 2.6,
        ),
      );

      await tester.pumpWidget(_app(WaterPredictionCard(repository: repository)));
      await tester.pumpAndSettle();

      expect(find.text('Your daily water target'), findsOneWidget);
      expect(find.text('2.3 L of water a day'), findsOneWidget);
      expect(find.text('Usual range: 2.0 to 2.6 L'), findsOneWidget);
      expect(
        find.text(
          'From your weight, age and activity, not a medical requirement.',
        ),
        findsOneWidget,
      );
      // The body carries the person's own numbers.
      expect(repository.lastInput?.weightKg, 78);
      expect(repository.lastInput?.heightCm, 178);
      expect(repository.lastInput?.sex, 'male');
    });

    testWidgets('no weight means no call and no number', (
      WidgetTester tester,
    ) async {
      final _FakePrediction repository = _FakePrediction();
      await tester.pumpWidget(_app(WaterPredictionCard(repository: repository)));
      await tester.pumpAndSettle();

      expect(repository.lastInput, isNull);
      expect(
        find.text(
          'Add your weight and date of birth in the profile to see your target.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('L of water a day'), findsNothing);
    });

    testWidgets('a failure says so and offers a retry', (
      WidgetTester tester,
    ) async {
      await _completeProfile();
      final _FakePrediction repository = _FakePrediction(
        error: Exception('offline'),
      );
      await tester.pumpWidget(_app(WaterPredictionCard(repository: repository)));
      await tester.pumpAndSettle();

      expect(
        find.text('The target could not be worked out right now.'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('Arabic copy names the litres', (WidgetTester tester) async {
      await _completeProfile();
      final _FakePrediction repository = _FakePrediction(
        prediction: const WaterPrediction(
          status: 'ok',
          drinkingWaterL: 2.3,
          rangeLowL: 2.0,
          rangeHighL: 2.6,
        ),
      );
      await tester.pumpWidget(
        _app(WaterPredictionCard(repository: repository), locale: const Locale('ar')),
      );
      await tester.pumpAndSettle();

      expect(find.text('توصية الماء اليومية'), findsOneWidget);
      expect(find.text('2.3 لتر ماء يومياً'), findsOneWidget);
    });
  });
}
