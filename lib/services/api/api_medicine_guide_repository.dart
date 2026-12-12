import '../../models/medicine_guide.dart';
import '../medicine_guide_repository.dart';
import 'api_client.dart';
import 'api_routes.dart';

/// Talks to the medicine guide on the AI service.
class ApiMedicineGuideRepository implements MedicineGuideRepository {
  ApiMedicineGuideRepository({ApiClient? client})
    : _client = client ?? ApiClient.shared;

  final ApiClient _client;

  @override
  Future<MedicineGuideResult> guide({
    required String query,
    required String lang,
  }) async {
    final ApiResponse response = await _client.post(
      ApiRoutes.medicineGuide,
      body: <String, Object?>{'query': query, 'lang': lang},
      authenticated: true,
    );
    return MedicineGuideResult.fromJson(response.json);
  }

  @override
  Future<List<MedicineTopic>> topics() async {
    final ApiResponse response = await _client.get(
      ApiRoutes.medicineNeeds,
      authenticated: true,
    );
    final Object? needs = response.json['needs'];
    if (needs is! List) return const <MedicineTopic>[];
    return needs
        .whereType<Map<Object?, Object?>>()
        .map(
          (Map<Object?, Object?> item) => MedicineTopic.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .where((MedicineTopic topic) => topic.id.isNotEmpty)
        .toList(growable: false);
  }
}
