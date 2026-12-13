import '../../models/daily_plan.dart';
import '../daily_plan_repository.dart';
import 'api_client.dart';
import 'api_routes.dart';

/// Talks to `POST /api/ai/v1/daily-plan`.
class ApiDailyPlanRepository implements DailyPlanRepository {
  ApiDailyPlanRepository({ApiClient? client}) : _client = client ?? ApiClient.shared;

  final ApiClient _client;

  @override
  Future<DailyPlan> plan(DailyPlanInput input) async {
    final ApiResponse response = await _client.post(
      ApiRoutes.dailyPlan,
      body: input.toJson(),
      authenticated: true,
    );
    return DailyPlan.fromJson(response.json);
  }
}
