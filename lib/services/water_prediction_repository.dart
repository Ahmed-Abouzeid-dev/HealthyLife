import '../models/water_prediction.dart';

/// What the water target is built from. Only what the app really knows.
class WaterPredictionInput {
  const WaterPredictionInput({
    required this.weightKg,
    required this.ageYears,
    required this.sex,
    this.heightCm,
  });

  final double weightKg;
  final int ageYears;

  /// male or female.
  final String sex;
  final double? heightCm;

  Map<String, Object?> toJson() => <String, Object?>{
    'weight_kg': weightKg,
    'age_years': ageYears,
    'sex': sex,
    if (heightCm != null) 'height_cm': heightCm,
  };
}

/// The seam between the water screen and the AI service.
abstract class WaterPredictionRepository {
  Future<WaterPrediction> predict(WaterPredictionInput input);
}
