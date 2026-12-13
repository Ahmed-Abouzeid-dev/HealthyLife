import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/models/coach_chat.dart';
import 'package:healthylife/screens/coach/coach_chat_screen.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_coach_chat_repository.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/coach_chat_repository.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const ApiConfig _config = ApiConfig(
  baseUrl: 'https://api.test',
  requestTimeout: Duration(milliseconds: 500),
);

ApiCoachChatRepository _repository(MockClientHandler handler) =>
    ApiCoachChatRepository(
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

class _FakeChat implements CoachChatRepository {
  _FakeChat({
    this.welcomeFails = false,
    this.askError,
    this.reply = 'Drink a glass of water.',
    this.blocked = false,
  });

  final bool welcomeFails;
  final Object? askError;
  final String reply;
  final bool blocked;

  String lastMessage = '';
  String lastLang = '';
  CoachProfile? lastProfile;
  List<CoachHistoryTurn> lastHistory = const <CoachHistoryTurn>[];

  int asks = 0;

  @override
  Future<CoachWelcome> welcome({
    required String name,
    required String lang,
  }) async {
    if (welcomeFails) throw Exception('offline');
    return const CoachWelcome(
      greeting: 'Hi! Ask me anything.',
      suggestions: <String>['How much water should I drink?'],
    );
  }

  @override
  Future<CoachReply> ask({
    required String message,
    required String lang,
    CoachProfile? profile,
    List<CoachHistoryTurn> history = const <CoachHistoryTurn>[],
  }) async {
    asks++;
    lastMessage = message;
    lastLang = lang;
    lastProfile = profile;
    lastHistory = history;
    if (askError != null) throw askError!;
    return CoachReply(reply: reply, blocked: blocked);
  }

  @override
  Future<CoachToday?> today() async => const CoachToday(
    date: '2026-12-13',
    waterMl: 650,
    waterGoalMl: 2300,
    caloriesConsumed: 900,
    caloriesTarget: 2300,
    meals: 2,
  );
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

  group('the coach call', () {
    test('sends the message, the language and the snapshot, never a key', () async {
      late http.Request seen;
      final ApiCoachChatRepository repository = _repository((
        http.Request request,
      ) async {
        seen = request;
        return _json(<String, Object?>{'reply': 'ok', 'blocked': false});
      });

      final CoachReply reply = await repository.ask(
        message: 'How much water is left?',
        lang: 'en',
        profile: const CoachProfile(weightKg: 75, heightCm: 178, ageYears: 30, sex: 'male'),
        history: const <CoachHistoryTurn>[
          CoachHistoryTurn(fromCoach: false, text: 'hello'),
          CoachHistoryTurn(fromCoach: true, text: 'Hi! How can I help?'),
        ],
      );

      expect(seen.url.path, '/api/ai/v1/chat');
      expect(seen.headers['authorization'], 'Bearer token-123');
      expect(seen.headers.containsKey('x-api-key'), isFalse);
      final Map<String, dynamic> body =
          jsonDecode(seen.body) as Map<String, dynamic>;
      expect(body['message'], 'How much water is left?');
      expect(body['lang'], 'en');
      expect(body['include_log_context'], true);
      expect(body['profile'], <String, Object?>{
        'weight_kg': 75.0,
        'height_cm': 178.0,
        'age_years': 30,
        'sex': 'male',
      });
      // `today` is not part of the request at all any more.
      expect(body.containsKey('today'), isFalse);
      expect(body['history'], <Object?>[
        <String, Object?>{'role': 'user', 'content': 'hello'},
        <String, Object?>{'role': 'assistant', 'content': 'Hi! How can I help?'},
      ]);
      expect(body.containsKey('user_id'), isFalse);
      expect(reply.reply, 'ok');
    });

    test('an empty profile goes as an empty object and no history is left out', () async {
      late http.Request seen;
      final ApiCoachChatRepository repository = _repository((
        http.Request request,
      ) async {
        seen = request;
        return _json(<String, Object?>{'reply': 'ok'});
      });

      await repository.ask(
        message: 'hello',
        lang: 'ar',
        profile: const CoachProfile(),
      );

      final Map<String, dynamic> body =
          jsonDecode(seen.body) as Map<String, dynamic>;
      expect(body['profile'], <String, Object?>{});
      expect(body.containsKey('history'), isFalse);
      expect(body.containsKey('today'), isFalse);
    });

    test('a blocked answer is read as blocked', () async {
      final ApiCoachChatRepository repository = _repository((
        http.Request request,
      ) async => _json(<String, Object?>{'reply': 'I cannot help with that.', 'blocked': true}));

      final CoachReply reply = await repository.ask(message: 'x', lang: 'en');

      expect(reply.blocked, isTrue);
      expect(reply.reply, 'I cannot help with that.');
    });

    test('the dashboard body becomes the snapshot the paper asks for', () async {
      late http.Request seen;
      final ApiCoachChatRepository repository = _repository((
        http.Request request,
      ) async {
        seen = request;
        return _json(<String, Object?>{
          'succeeded': true,
          'data': <String, Object?>{
            'date': '2026-12-12T00:00:00',
            'water': <String, Object?>{'consumedMl': 650, 'dailyGoalMl': 2300},
            'nutrition': <String, Object?>{
              'consumedCalories': 900,
              'targetCalories': 2300,
              'entriesCount': 2,
            },
          },
        });
      });

      final CoachToday? today = await repository.today();

      expect(seen.url.path, '/api/Dashboard');
      expect(today?.date, '2026-12-12T00:00:00');
      expect(today?.waterMl, 650);
      expect(today?.meals, 2);
    });

    test('a dashboard that fails leaves the snapshot null', () async {
      final ApiCoachChatRepository repository = _repository((
        http.Request request,
      ) async => _json(<String, Object?>{'message': 'no'}, status: 500));

      expect(await repository.today(), isNull);
    });
  });

  group('the coach screen', () {
    testWidgets('opens with the greeting and its suggestions', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(CoachChatScreen(repository: _FakeChat())));
      await tester.pumpAndSettle();

      expect(find.text('Hi! Ask me anything.'), findsOneWidget);
      expect(find.text('How much water should I drink?'), findsOneWidget);
    });

    testWidgets('a failed welcome still opens with a local greeting', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(CoachChatScreen(repository: _FakeChat(welcomeFails: true))),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Hello! I am your coach in Healthy Life. Ask me about food, training or your day.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('sending a message shows it, then the reply', (
      WidgetTester tester,
    ) async {
      final _FakeChat chat = _FakeChat();
      await tester.pumpWidget(_app(CoachChatScreen(repository: chat)));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'What should I eat?');
      await tester.pump();
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      expect(chat.asks, 1);
      expect(chat.lastMessage, 'What should I eat?');
      expect(chat.lastLang, 'en');
      expect(find.text('What should I eat?'), findsOneWidget);
      expect(find.text('Drink a glass of water.'), findsOneWidget);
      // The suggestion chips are gone once the conversation starts.
      expect(find.text('How much water should I drink?'), findsNothing);
    });

    testWidgets('a suggestion sends itself', (WidgetTester tester) async {
      final _FakeChat chat = _FakeChat();
      await tester.pumpWidget(_app(CoachChatScreen(repository: chat)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('How much water should I drink?'));
      await tester.pumpAndSettle();

      expect(chat.asks, 1);
      expect(chat.lastMessage, 'How much water should I drink?');
    });

    testWidgets('a blocked answer closes the composer', (
      WidgetTester tester,
    ) async {
      final _FakeChat chat = _FakeChat(
        reply: 'I cannot help with that.',
        blocked: true,
      );
      await tester.pumpWidget(_app(CoachChatScreen(repository: chat)));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'something');
      await tester.pump();
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      expect(find.text('I cannot help with that.'), findsOneWidget);
      expect(
        find.text(
          'This conversation is closed. Start a new one for a different question.',
        ),
        findsOneWidget,
      );
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    });

    testWidgets('a failed send keeps the message and offers a retry', (
      WidgetTester tester,
    ) async {
      final _FakeChat failing = _FakeChat(askError: Exception('offline'));
      await tester.pumpWidget(_app(CoachChatScreen(repository: failing)));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'hello coach');
      await tester.pump();
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      expect(
        find.text('The coach did not answer. Check the connection and try again.'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('hello coach'), findsOneWidget);
    });

    testWidgets('Arabic opens right to left with Arabic copy', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(CoachChatScreen(repository: _FakeChat()), locale: const Locale('ar')),
      );
      await tester.pumpAndSettle();

      expect(find.text('المدرب'), findsOneWidget);
      expect(find.text('اكتب سؤالك'), findsOneWidget);
    });
  });
}
