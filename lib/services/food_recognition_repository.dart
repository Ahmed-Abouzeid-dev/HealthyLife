import '../models/food_suggestion.dart';

/// The photo is larger than the service accepts (12 MB).
class PhotoTooLargeException implements Exception {
  const PhotoTooLargeException();
}

/// Reads a meal photo: what dishes are in it, and how much of one was eaten.
abstract class FoodRecognitionRepository {
  /// The closest dishes, best first. Empty when the photo shows nothing the
  /// service knows.
  Future<List<FoodSuggestion>> recognize(String photoPath, {int topK = 3});

  /// The portion and its nutrition for one dish, worked out by the service.
  Future<FoodPortion> portion(String dishId, {double? grams});
}

/// The default: nothing reads photos, so every photo is left as it is.
class PendingFoodRecognitionRepository implements FoodRecognitionRepository {
  const PendingFoodRecognitionRepository();

  @override
  Future<List<FoodSuggestion>> recognize(
    String photoPath, {
    int topK = 3,
  }) async => const <FoodSuggestion>[];

  @override
  Future<FoodPortion> portion(String dishId, {double? grams}) async =>
      const FoodPortion();
}
