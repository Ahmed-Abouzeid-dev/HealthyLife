import 'dart:io';

import '../../models/food_suggestion.dart';
import '../food_recognition_repository.dart';
import 'api_client.dart';
import 'api_routes.dart';

/// `POST /api/ai/v1/food/recognize` and `POST /api/ai/v1/food/portion`.
class ApiFoodRecognitionRepository implements FoodRecognitionRepository {
  ApiFoodRecognitionRepository({ApiClient? client})
    : _client = client ?? ApiClient.shared;

  final ApiClient _client;

  @override
  Future<List<FoodSuggestion>> recognize(
    String photoPath, {
    int topK = 3,
  }) async {
    final List<int> bytes = await File(photoPath).readAsBytes();
    if (bytes.length > 12 * 1024 * 1024) {
      throw const PhotoTooLargeException();
    }
    final ApiResponse response = await _client.postMultipart(
      ApiRoutes.foodRecognize,
      bytes: bytes,
      fileName: photoPath.split('/').last,
      fields: <String, String>{'top_k': '$topK'},
      authenticated: true,
      // Recognition runs a model, so this waits longer than a plain call.
      fileField: 'image',
      timeout: const Duration(seconds: 90),
    );
    final Object? candidates = response.json['candidates'];
    if (candidates is! List) return const <FoodSuggestion>[];
    return candidates
        .whereType<Map<Object?, Object?>>()
        .map(
          (Map<Object?, Object?> item) =>
              FoodSuggestion.fromJson(Map<String, dynamic>.from(item)),
        )
        .where((FoodSuggestion item) => item.dishId.isNotEmpty)
        .take(topK)
        .toList(growable: false);
  }

  @override
  Future<FoodPortion> portion(String dishId, {double? grams}) async {
    final ApiResponse response = await _client.postFields(
      ApiRoutes.foodPortion,
      fields: <String, String>{
        'dish_id': dishId,
        if (grams != null) 'grams': '$grams',
      },
      authenticated: true,
      timeout: const Duration(seconds: 60),
    );
    return FoodPortion.fromJson(response.json);
  }
}
