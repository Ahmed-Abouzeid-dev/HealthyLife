import '../ai_log_sync.dart';
import 'api_client.dart';
import 'api_routes.dart';

/// Sends the app's own saves to the AI service so it can keep the day's
/// picture. Every failure is dropped: the local save already happened.
class ApiAiLogSync implements AiLogSync {
  ApiAiLogSync({ApiClient? client}) : _client = client ?? ApiClient.shared;

  final ApiClient _client;

  @override
  Future<void> water(double ml) async {
    await _client.post(
      ApiRoutes.aiWaterLog,
      body: <String, Object?>{'ml': ml},
      authenticated: true,
    );
  }

  @override
  Future<void> meal({required String dishId, required double grams}) async {
    await _client.post(
      ApiRoutes.aiMealLog,
      body: <String, Object?>{'dish_id': dishId, 'grams': grams},
      authenticated: true,
    );
  }
}
