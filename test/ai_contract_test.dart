import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/models/coach_chat.dart';
import 'package:healthylife/models/voice_reading.dart';
import 'package:healthylife/screens/coach/coach_chat_screen.dart';
import 'package:healthylife/services/coach_chat_repository.dart';
import 'package:healthylife/services/coach_voice_recorder.dart';
import 'package:healthylife/services/coach_voice_repository.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';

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
    return CoachReply(
      reply: 'Noted.',
      waterTargetLiters: 2.3,
      waterTargetRangeL: const <double>[1.9, 2.7],
      cautions: const <String>['Careful with salty food.'],
      disclaimers: const <String>['Not medical advice.'],
    );
  }

  @override
  Future<CoachToday?> today() async => null;
}

class _FakeVoice implements CoachVoiceRepository {
  _FakeVoice(this.reading);

  final VoiceReading reading;

  @override
  Future<VoiceStatus> status() async => const VoiceStatus(available: true);

  @override
  Future<VoiceReading> read({
    required String filePath,
    required String lang,
    required String day,
  }) async => reading;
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

Widget _app(Widget child) {
  AppPalette.current = AppPalette.light;
  return MaterialApp(
    locale: const Locale('en'),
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

  group('the chat reply', () {
    test('reads the water target the service really sends', () {
      final CoachReply reply = CoachReply.fromJson(<String, dynamic>{
        'reply': 'About 2.3 litres.',
        'grounding': <String, Object?>{
          'water_target': <String, Object?>{
            'drinking_water_l': 2.3,
            'total_water_l': 2.9,
            'range_l': <Object?>[1.9, 2.7],
          },
        },
        'cautions': <Object?>['Careful with salty food.'],
        'disclaimers': <Object?>['Not medical advice.'],
      });

      expect(reply.waterTargetLiters, 2.3);
      expect(reply.waterTargetRangeL, <double>[1.9, 2.7]);
      expect(reply.note, 'Careful with salty food. Not medical advice.');
    });

    test('still reads the older key shapes', () {
      final CoachReply reply = CoachReply.fromJson(<String, dynamic>{
        'reply': 'x',
        'grounding': <String, Object?>{
          'water_target': <String, Object?>{'liters': 2.0},
        },
      });

      expect(reply.waterTargetLiters, 2.0);
      expect(reply.note, isNull);
    });

    testWidgets('the target, its range and the note are shown', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          CoachChatScreen(
            repository: _FakeChat(),
            voiceRepository: _FakeVoice(const VoiceReading()),
            recorder: _FakeRecorder(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'how much water?');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();

      expect(
        find.text('Your recommended target: 2.3 L a day (range 1.9-2.7)'),
        findsOneWidget,
      );
      expect(find.text('Careful with salty food. Not medical advice.'), findsOneWidget);
    });

    testWidgets('a message over the limit is not sent and stays out of history', (
      WidgetTester tester,
    ) async {
      final _FakeChat chat = _FakeChat();
      await tester.pumpWidget(
        _app(
          CoachChatScreen(
            repository: chat,
            voiceRepository: _FakeVoice(const VoiceReading()),
            recorder: _FakeRecorder(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final String long = 'a' * 2500;
      await tester.enterText(find.byType(TextField), long);
      await tester.pumpAndSettle();

      // The box holds the message to the limit, and nothing was sent.
      expect(chat.lastMessage, isEmpty);
      final TextField field = tester.widget<TextField>(find.byType(TextField));
      expect(field.maxLength, CoachChatScreen.messageLimit);

      await tester.enterText(find.byType(TextField), 'short');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();

      expect(chat.lastMessage, 'short');
      for (final CoachHistoryTurn turn in chat.lastHistory) {
        expect(turn.text.length, lessThanOrEqualTo(CoachChatScreen.messageLimit));
      }
    });
  });

  group('the voice card', () {
    testWidgets('lists every food the sentence named', (WidgetTester tester) async {
      const VoiceReading heard = VoiceReading(
        action: 'meal',
        transcript: 'اكلت كشري وطعمية',
        entryName: 'Koshari',
        items: <VoiceItem>[
          VoiceItem(name: 'Koshari', grams: 350, kcal: 555),
          VoiceItem(name: 'Taameya', grams: 120, kcal: 240),
        ],
      );
      await tester.pumpWidget(
        _app(
          CoachChatScreen(
            repository: _FakeChat(),
            voiceRepository: _FakeVoice(heard),
            recorder: _FakeRecorder(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.mic_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.stop_circle_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Koshari · 350 g · 555 kcal'), findsOneWidget);
      expect(find.text('Taameya · 120 g · 240 kcal'), findsOneWidget);
    });
  });
}
