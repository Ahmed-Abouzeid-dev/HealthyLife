import '../../models/vitals_assessment.dart';
import '../vitals_analyzer.dart';
import 'api_client.dart';
import 'api_routes.dart';

/// Reads a measurement through the analyzer.
///
/// The endpoint takes a list of readings, so the screen can send the one the
/// user tapped and get its category and advice back.
class ApiVitalsAnalyzer implements VitalsAnalyzer {
  ApiVitalsAnalyzer({ApiClient? client}) : _client = client ?? ApiClient.shared;

  final ApiClient _client;

  @override
  Future<VitalsAssessment> analyze({
    required List<VitalReadingInput> readings,
    required String lang,
    int? heightCm,
    String? goal,
  }) async {
    final ApiResponse response = await _client.post(
      ApiRoutes.vitalsAnalyze,
      body: <String, Object?>{
        'lang': lang,
        if (heightCm != null) 'height_cm': heightCm,
        if (goal != null) 'goal': goal,
        'readings': readings
            .map((VitalReadingInput reading) => reading.toJson())
            .toList(),
      },
      authenticated: true,
    );
    return VitalsAssessment.fromJson(response.json);
  }
}
