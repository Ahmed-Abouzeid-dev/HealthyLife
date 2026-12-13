import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/models/coach_chat.dart';
import 'package:healthylife/models/food_suggestion.dart';
import 'package:healthylife/screens/coach/coach_chat_screen.dart';
import 'package:healthylife/services/ai_log_sync.dart';
import 'package:healthylife/services/api/api_ai_log_sync.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_coach_chat_repository.dart';
import 'package:healthylife/services/api/api_coach_voice_repository.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_exception.dart';
import 'package:healthylife/services/api/api_food_recognition_repository.dart';
import 'package:healthylife/services/coach_chat_repository.dart';
import 'package:healthylife/services/coach_voice_recorder.dart';
import 'package:healthylife/services/coach_voice_repository.dart';
import 'package:healthylife/models/voice_reading.dart';
import 'package:healthylife/services/food_recognition_repository.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';

const ApiConfig _config = ApiConfig(
  baseUrl: 'https://api.test',
  requestTimeout: Duration(milliseconds: 500),
);

ApiClient _client(MockClientHandler handler) => ApiClient(
  config: _config,
  readAccessToken: () async => 'token-123',
  httpClient: MockClient(handler),
);

http.Response _json(Object? body, {int status = 200}) => http.Response(
  jsonEncode(body),
  status,
  headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
);

class _FakeChat implements CoachChatRepository {
  String lastMessage = '';
  List<CoachHistoryTurn> lastHistory = const <CoachHistoryTurn>[];
  CoachProfile? lastProfile;

  @override
  Future<CoachWelcome> welcome({
    required String name,
    required String lang,
  }) async => const CoachWelcome(greeting: 'Hi!');

  @override
  Future<CoachReply> ask({
    required String message,
    required String lang,
    CoachProfile? profile,
    List<CoachHistoryTurn> history = const <CoachHistoryTurn>[],
  }) async {
    lastMessage = message;
    lastHistory = history;
    lastProfile = profile;
    return const CoachReply(reply: 'Drink up.', waterTargetLiters: 2.3);
  }

  @override
  Future<CoachToday?> today() async => null;
}

class _FakeVoice implements CoachVoiceRepository {
  _FakeVoice({this.error});

  final Object? error;

  @override
  Future<VoiceStatus> status() async => const VoiceStatus(available: true);

  @override
  Future<VoiceReading> read({
    required String filePath,
    required String lang,
    required String day,
  }) async {
    if (error != null) throw error!;
    return const VoiceReading(action: 'meal', transcript: 'koshari', entryName: 'Koshari');
  }
}

class _FakeRecorder implements CoachVoiceRecorder {
  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<String> start() async => '/tmp/voice.m4a';

  @override
  Future<String?> stop() async => '/tmp/voice.m4a';

  @override
  Future<void> cancel() async {}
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AppPalette.current = AppPalette.light;
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
  });

  group('the voice call', () {
    test('sends the clip as the audio part', () async {
      late http.Request seen;
      final ApiCoachVoiceRepository repository = ApiCoachVoiceRepository(
        client: _client((http.Request request) async {
          seen = request;
          return _json(<String, Object?>{
            'transcription': <String, Object?>{'text': 'اكلت كشري'},
            'parsed': <String, Object?>{'action': 'meal', 'dish_name': 'Koshari'},
            'logged': null,
          });
        }),
      );
      final File file = File('${Directory.systemTemp.path}/voice-part.m4a')
        ..writeAsBytesSync(<int>[0, 1, 2]);
      addTearDown(() {
        if (file.existsSync()) file.deleteSync();
      });

      await repository.read(filePath: file.path, lang: 'ar', day: '2026-12-13');

      expect(seen.url.path, '/api/ai/v1/log/voice');
      expect(seen.body.contains('name="audio"'), isTrue);
    });

    testWidgets('a 413 reads as the file being too large', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          CoachChatScreen(
            repository: _FakeChat(),
            voiceRepository: _FakeVoice(
              error: ApiException(failure: ApiFailure.business, statusCode: 413),
            ),
            recorder: _FakeRecorder(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.mic_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.stop_circle_rounded));
      await tester.pumpAndSettle();

      expect(
        find.text('The recording is longer than 10 MB. Keep it short, one sentence.'),
        findsOneWidget,
      );
    });
  });

  group('the chat', () {
    test('sends the profile every time and the water target comes back', () async {
      late http.Request seen;
      final ApiCoachChatRepository repository = ApiCoachChatRepository(
        client: _client((http.Request request) async {
          seen = request;
          return _json(<String, Object?>{
            'reply': 'About 2.3 litres.',
            'grounding': <String, Object?>{
              'water_target': <String, Object?>{'liters': 2.3},
            },
          });
        }),
      );

      final CoachReply reply = await repository.ask(
        message: 'how much water',
        lang: 'en',
        profile: const CoachProfile(weightKg: 75, ageYears: 22, sex: 'male'),
        history: const <CoachHistoryTurn>[
          CoachHistoryTurn(fromCoach: false, text: 'hello'),
        ],
      );

      final Map<String, dynamic> body =
          jsonDecode(seen.body) as Map<String, dynamic>;
      expect(body['profile'], <String, Object?>{
        'weight_kg': 75.0,
        'age_years': 22,
        'sex': 'male',
      });
      expect(body['history'], <Object?>[
        <String, Object?>{'role': 'user', 'content': 'hello'},
      ]);
      expect(reply.waterTargetLiters, 2.3);
    });

    testWidgets('the target is shown after an answer that carries one', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          CoachChatScreen(
            repository: _FakeChat(),
            voiceRepository: _FakeVoice(),
            recorder: _FakeRecorder(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'how much water?');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();

      expect(
        find.text('Your recommended target: 2.3 L a day'),
        findsOneWidget,
      );
    });
  });

  group('the log sync', () {
    test('a saved glass is sent as millilitres', () async {
      late http.Request seen;
      final ApiAiLogSync sync = ApiAiLogSync(
        client: _client((http.Request request) async {
          seen = request;
          return _json(<String, Object?>{});
        }),
      );

      await sync.water(250);

      expect(seen.url.path, '/api/ai/v1/water/log');
      expect(jsonDecode(seen.body), <String, Object?>{'ml': 250.0});
    });

    test('a catalog meal is sent with its dish and grams', () async {
      late http.Request seen;
      final ApiAiLogSync sync = ApiAiLogSync(
        client: _client((http.Request request) async {
          seen = request;
          return _json(<String, Object?>{});
        }),
      );

      await sync.meal(dishId: 'koshari', grams: 350);

      expect(seen.url.path, '/api/ai/v1/log/meal');
      expect(jsonDecode(seen.body), <String, Object?>{
        'dish_id': 'koshari',
        'grams': 350.0,
      });
    });

    test('a failing sync is dropped and never reaches the caller', () async {
      final ApiAiLogSync sync = ApiAiLogSync(
        client: _client((http.Request request) async => _json(<String, Object?>{}, status: 500)),
      );

      // Nothing throws: the caller's save already happened.
      syncQuietly(() => sync.water(250));
    });
  });

  group('the food photo', () {
    test('the photo goes as the image part and three dishes come back', () async {
      late http.Request seen;
      final ApiFoodRecognitionRepository repository = ApiFoodRecognitionRepository(
        client: _client((http.Request request) async {
          seen = request;
          return _json(<String, Object?>{
            'candidates': <Object?>[
              <String, Object?>{
                'dish_id': 'koshari',
                'name_en': 'Koshari',
                'name_ar': 'كشري',
                'confidence': 0.8,
                'kcal_100g': 160,
              },
              <String, Object?>{
                'dish_id': 'ful',
                'name_en': 'Ful medames',
                'confidence': 0.1,
              },
            ],
          });
        }),
      );
      final File photo = File('${Directory.systemTemp.path}/meal.jpg')
        ..writeAsBytesSync(<int>[9, 9, 9]);
      addTearDown(() {
        if (photo.existsSync()) photo.deleteSync();
      });

      final List<FoodSuggestion> found = await repository.recognize(photo.path);

      expect(seen.url.path, '/api/ai/v1/food/recognize');
      expect(seen.body.contains('name="image"'), isTrue);
      expect(seen.body.contains('name="top_k"'), isTrue);
      expect(found.map((FoodSuggestion s) => s.dishId).toList(), <String>[
        'koshari',
        'ful',
      ]);
      expect(found.first.name(arabic: true), 'كشري');
    });

    test('the portion comes back with its nutrition', () async {
      final ApiFoodRecognitionRepository repository = ApiFoodRecognitionRepository(
        client: _client((http.Request request) async {
          return _json(<String, Object?>{
            'dish_id': 'koshari',
            'grams': 350,
            'nutrition': <String, Object?>{
              'kcal': 555,
              'protein_g': 18,
              'carbs_g': 90,
              'fat_g': 12,
            },
          });
        }),
      );

      final FoodPortion portion = await repository.portion('koshari');

      expect(portion.grams, 350);
      expect(portion.caloriesKcal, 555);
      expect(portion.proteinG, 18);
    });

    test('a photo over 12 MB is refused before it is uploaded', () async {
      bool called = false;
      final ApiFoodRecognitionRepository repository = ApiFoodRecognitionRepository(
        client: _client((http.Request request) async {
          called = true;
          return _json(<String, Object?>{});
        }),
      );
      final File photo = File('${Directory.systemTemp.path}/big.jpg');
      final RandomAccessFile handle = photo.openSync(mode: FileMode.write);
      handle.truncateSync(12 * 1024 * 1024 + 1);
      handle.closeSync();
      addTearDown(() {
        if (photo.existsSync()) photo.deleteSync();
      });

      await expectLater(
        repository.recognize(photo.path),
        throwsA(isA<PhotoTooLargeException>()),
      );
      expect(called, isFalse);
    });
  });
}
