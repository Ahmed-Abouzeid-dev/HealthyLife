import '../../models/water_prediction.dart';
import '../water_prediction_repository.dart';
import 'api_client.dart';
import 'api_routes.dart';

/// Talks to `POST /api/ai/water/predict`.
class ApiWaterPredictionRepository implements WaterPredictionRepository {
  ApiWaterPredictionRepository({ApiClient? client})
    : _client = client ?? ApiClient.shared;

  final ApiClient _client;

  @override
  Future<WaterPrediction> predict(WaterPredictionInput input) async {
    final ApiResponse response = await _client.post(
      ApiRoutes.waterPredict,
      body: input.toJson(),
      authenticated: true,
    );
    return WaterPrediction.fromJson(response.json);
  }
}
