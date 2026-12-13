import '../../models/coach_chat.dart';
import '../coach_chat_repository.dart';
import 'api_client.dart';
import 'api_routes.dart';

/// Talks to the coach on the AI service, through the backend's proxy.
///
/// The backend holds the service key and takes the user from the JWT, so
/// nothing here sends a key or a user id.
class ApiCoachChatRepository implements CoachChatRepository {
  ApiCoachChatRepository({ApiClient? client})
    : _client = client ?? ApiClient.shared;

  final ApiClient _client;

  @override
  Future<CoachWelcome> welcome({
    required String name,
    required String lang,
  }) async {
    final ApiResponse response = await _client.post(
      ApiRoutes.chatWelcome,
      body: <String, Object?>{'name': name, 'lang': lang},
      authenticated: true,
    );
    return CoachWelcome.fromJson(response.json);
  }

  @override
  Future<CoachReply> ask({
    required String message,
    required String lang,
    CoachProfile? profile,
    List<CoachHistoryTurn> history = const <CoachHistoryTurn>[],
  }) async {
    final ApiResponse response = await _client.post(
      ApiRoutes.chat,
      body: <String, Object?>{
        'message': message,
        'lang': lang,
        // The profile goes every time, with only the values the app really
        // has: the answer is calculated from it, and a missing number is left
        // out instead of guessed.
        'profile': (profile ?? const CoachProfile()).toJson(),
        'include_log_context': true,
        // The last 20 turns, so the coach can follow a follow-up question.
        if (history.isNotEmpty)
          'history': history
              .take(20)
              .map((CoachHistoryTurn turn) => turn.toJson())
              .toList(growable: false),
      },
      authenticated: true,
    );
    return CoachReply.fromJson(response.json);
  }

  @override
  Future<CoachToday?> today() async {
    try {
      final ApiResponse response = await _client.get(
        ApiRoutes.dashboard,
        authenticated: true,
      );
      return CoachToday.fromDashboard(response.json);
    } catch (_) {
      // A dashboard that cannot be read is not a reason to fail the chat.
      return null;
    }
  }
}
