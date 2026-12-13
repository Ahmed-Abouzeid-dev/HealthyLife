import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/models/coach_chat.dart';
import 'package:healthylife/models/voice_reading.dart';
import 'package:healthylife/screens/coach/coach_chat_screen.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_coach_voice_repository.dart';
import 'package:healthylife/services/coach_chat_repository.dart';
import 'package:healthylife/services/coach_voice_recorder.dart';
import 'package:healthylife/services/coach_voice_repository.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const ApiConfig _config = ApiConfig(
  baseUrl: 'https://api.test',
  requestTimeout: Duration(milliseconds: 500),
);

ApiCoachVoiceRepository _repository(MockClientHandler handler) =>
    ApiCoachVoiceRepository(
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
  String lastMessage = '';
  List<CoachHistoryTurn> lastHistory = const <CoachHistoryTurn>[];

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
    return const CoachReply(reply: 'Noted.');
  }

  @override
  Future<CoachToday?> today() async => null;
}

class _FakeVoice implements CoachVoiceRepository {
  _FakeVoice({this.available = true, this.reading});

  final bool available;
  final VoiceReading? reading;
  int statusCalls = 0;
  int readCalls = 0;

  @override
  Future<VoiceStatus> status() async {
    statusCalls++;
    return VoiceStatus(available: available, backend: 'faster_whisper');
  }

  @override
  Future<VoiceReading> read({
    required String filePath,
    required String lang,
    required String day,
  }) async {
    readCalls++;
    return reading ??
        const VoiceReading(
          status: 'ok',
          action: 'meal',
          transcript: 'koshari',
          entryName: 'Koshari',
          kcal: 555,
        );
  }
}

class _FakeRecorder implements CoachVoiceRecorder {
  _FakeRecorder({this.permission = true});

  final bool permission;
  bool started = false;
  bool cancelled = false;

  @override
  Future<bool> hasPermission() async => permission;

  @override
  Future<String> start() async {
    started = true;
    return '/tmp/voice.m4a';
  }

  @override
  Future<String?> stop() async => '/tmp/voice.m4a';

  @override
  Future<void> cancel() async {
    cancelled = true;
  }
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

  group('the voice route', () {
    test('status is read from the service', () async {
      late http.Request seen;
      final ApiCoachVoiceRepository repository = _repository((
        http.Request request,
      ) async {
        seen = request;
        return _json(<String, Object?>{'available': true, 'backend': 'faster_whisper'});
      });

      final VoiceStatus status = await repository.status();

      expect(seen.url.path, '/api/ai/v1/voice/status');
      expect(status.available, isTrue);
    });

    test('the recording goes with dry_run so nothing is saved', () async {
      late http.Request seen;
      final ApiCoachVoiceRepository repository = _repository((
        http.Request request,
      ) async {
        seen = request;
        return _json(<String, Object?>{
          'transcription': <String, Object?>{'text': 'اكلت طبق كشري'},
          'parsed': <String, Object?>{
            'action': 'meal',
            'dish_name': 'Koshari',
            'grams': 350,
            'nutrition': <String, Object?>{'kcal': 555, 'protein_g': 18},
            'needs_clarification': false,
          },
          'logged': null,
        });
      });

      final File file = File(
        '${Directory.systemTemp.path}/coach-voice-test.m4a',
      )..writeAsBytesSync(<int>[0, 1, 2, 3]);
      addTearDown(() {
        if (file.existsSync()) file.deleteSync();
      });

      final VoiceReading reading = await repository.read(
        filePath: file.path,
        lang: 'ar',
        day: '2026-12-13',
      );

      expect(seen.url.path, '/api/ai/v1/log/voice');
      expect(seen.url.queryParameters['dry_run'], 'true');
      expect(seen.url.queryParameters['day'], '2026-12-13');
      expect(reading.transcript, 'اكلت طبق كشري');
      expect(reading.kcal, 555);
      expect(reading.needsConfirmation, isTrue);
      expect(reading.understood, isTrue);
    });
  });

  test('a clip over 10 MB is refused before it is uploaded', () async {
    bool called = false;
    final ApiCoachVoiceRepository repository = _repository((
      http.Request request,
    ) async {
      called = true;
      return _json(<String, Object?>{});
    });
    final File file = File(
      '${Directory.systemTemp.path}/coach-voice-big.m4a',
    );
    final RandomAccessFile handle = file.openSync(mode: FileMode.write);
    handle.truncateSync(10 * 1024 * 1024 + 1);
    handle.closeSync();
    addTearDown(() {
      if (file.existsSync()) file.deleteSync();
    });

    await expectLater(
      repository.read(filePath: file.path, lang: 'ar', day: '2026-12-13'),
      throwsA(isA<VoiceTooLargeException>()),
    );
    expect(called, isFalse);
  });

  group('the microphone in the chat', () {
    testWidgets('an unavailable service turns the mic off with a reason', (
      WidgetTester tester,
    ) async {
      final _FakeVoice voice = _FakeVoice(available: false);
      await tester.pumpWidget(
        _app(
          CoachChatScreen(
            repository: _FakeChat(),
            voiceRepository: voice,
            recorder: _FakeRecorder(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.mic_rounded));
      await tester.pumpAndSettle();

      expect(voice.statusCalls, 1);
      expect(
        find.text(
          'Voice is not available right now. You can still type.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('what was heard is shown before anything is sent', (
      WidgetTester tester,
    ) async {
      final _FakeChat chat = _FakeChat();
      final _FakeVoice voice = _FakeVoice(
        reading: const VoiceReading(
          status: 'ok',
          transcript: 'I ate a plate of koshari',
          entryName: 'Koshari',
          kcal: 555,
          needsConfirmation: true,
        ),
      );
      final _FakeRecorder recorder = _FakeRecorder();

      await tester.pumpWidget(
        _app(
          CoachChatScreen(
            repository: chat,
            voiceRepository: voice,
            recorder: recorder,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.mic_rounded));
      await tester.pumpAndSettle();
      expect(recorder.started, isTrue);

      // Stop and read it.
      await tester.tap(find.byIcon(Icons.stop_circle_rounded));
      await tester.pumpAndSettle();

      expect(voice.readCalls, 1);
      expect(find.text('What was heard'), findsOneWidget);
      expect(find.text('I ate a plate of koshari'), findsOneWidget);
      expect(chat.lastMessage, isEmpty, reason: 'nothing sent yet');

      await tester.tap(find.text('Send it'));
      await tester.pumpAndSettle();

      expect(chat.lastMessage, 'I ate a plate of koshari');
      // The greeting that came before it travels with the question.
      expect(chat.lastHistory, isNotEmpty);
      expect(chat.lastHistory.first.fromCoach, isTrue);
      expect(find.text('What was heard'), findsNothing);
    });

    testWidgets('a recording can be thrown away', (WidgetTester tester) async {
      final _FakeChat chat = _FakeChat();
      final _FakeRecorder recorder = _FakeRecorder();

      await tester.pumpWidget(
        _app(
          CoachChatScreen(
            repository: chat,
            voiceRepository: _FakeVoice(),
            recorder: recorder,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.mic_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      expect(recorder.cancelled, isTrue);
      expect(find.byIcon(Icons.stop_circle_rounded), findsNothing);
      expect(chat.lastMessage, isEmpty);
    });

    testWidgets('a refused microphone says what to do', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          CoachChatScreen(
            repository: _FakeChat(),
            voiceRepository: _FakeVoice(),
            recorder: _FakeRecorder(permission: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.mic_rounded));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'The microphone is not allowed for this app. Allow it in the phone settings.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('an unclear recording is not sent', (WidgetTester tester) async {
      final _FakeChat chat = _FakeChat();
      await tester.pumpWidget(
        _app(
          CoachChatScreen(
            repository: chat,
            voiceRepository: _FakeVoice(
              reading: const VoiceReading(
            status: 'ok',
            action: 'unknown',
            transcript: 'mmm',
          ),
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
        find.text('The recording was not clear. Try again, or type it.'),
        findsOneWidget,
      );
      expect(chat.lastMessage, isEmpty);
    });
  });
}
