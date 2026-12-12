import '../models/coach_chat.dart';

/// The seam between the coach screen and the AI service.
abstract class CoachChatRepository {
  /// The greeting and the starting questions.
  Future<CoachWelcome> welcome({required String name, required String lang});

  /// One answer, whole: the service does not stream.
  Future<CoachReply> ask({
    required String message,
    required String lang,
    CoachProfile? profile,
    CoachToday? today,
  });

  /// Today's numbers from the dashboard, or null when it is not available.
  Future<CoachToday?> today();
}
