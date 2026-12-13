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
    List<CoachHistoryTurn> history = const <CoachHistoryTurn>[],
  });

  /// Today's numbers from the dashboard, or null when it is not available.
  ///
  /// The chat no longer sends this: the service builds today itself from the
  /// signed-in user. Kept for screens that want to show the numbers.
  Future<CoachToday?> today();
}
