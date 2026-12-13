import '../models/voice_reading.dart';

/// The clip is longer than the service accepts (10 MB).
class VoiceTooLargeException implements Exception {
  const VoiceTooLargeException();
}

/// Whether the service can transcribe at all.
class VoiceStatus {
  const VoiceStatus({this.available = false, this.backend = ''});

  final bool available;
  final String backend;
}

/// The seam between the chat screen and the voice route.
///
/// The audio route is `POST /api/ai/v1/log/voice` with `dry_run=true`, so the
/// service says what it heard and writes nothing until the person confirms.
abstract class CoachVoiceRepository {
  Future<VoiceStatus> status();

  /// Sends one recording and returns what was heard. Nothing is saved.
  Future<VoiceReading> read({
    required String filePath,
    required String lang,
    required String day,
  });
}
