import 'dart:io';

import '../../models/voice_reading.dart';
import '../coach_voice_repository.dart';
import 'api_client.dart';
import 'api_routes.dart';

/// Talks to `GET /api/ai/v1/voice/status` and `POST /api/ai/v1/log/voice`.
class ApiCoachVoiceRepository implements CoachVoiceRepository {
  ApiCoachVoiceRepository({ApiClient? client}) : _client = client ?? ApiClient.shared;

  final ApiClient _client;

  @override
  Future<VoiceStatus> status() async {
    final ApiResponse response = await _client.get(
      ApiRoutes.voiceStatus,
      authenticated: true,
    );
    return VoiceStatus(
      available: response.json['available'] as bool? ?? false,
      backend: '${response.json['backend'] ?? ''}'.trim(),
    );
  }

  @override
  Future<VoiceReading> read({
    required String filePath,
    required String lang,
    required String day,
  }) async {
    // `dry_run=true` is what makes this safe: the service answers with what it
    // heard and writes nothing until the person confirms.
    // The service takes the clip as the `audio` part and reads the language
    // from the audio itself; `lang` stays in the signature for callers.
    // The service refuses anything over 10 MB; stop before uploading.
    final List<int> bytes = await File(filePath).readAsBytes();
    if (bytes.length > 10 * 1024 * 1024) {
      throw const VoiceTooLargeException();
    }
    final String name = filePath.split('/').last;
    final ApiResponse response = await _client.postMultipart(
      '${ApiRoutes.voiceLog}?dry_run=true&day=$day',
      bytes: bytes,
      fileName: name.isEmpty ? 'voice.m4a' : name,
      fields: const <String, String>{},
      authenticated: true,
      // The service names the clip `audio`, and transcribing it takes about
      // seven seconds on the server, so this waits longer than the default.
      fileField: 'audio',
      timeout: const Duration(seconds: 90),
    );
    return VoiceReading.fromJson(response.json);
  }
}
