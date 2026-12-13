import '../models/daily_plan.dart';

/// What the day's plan is built from: the profile, the goal, and the log.
class DailyPlanInput {
  const DailyPlanInput({
    required this.weightKg,
    required this.heightCm,
    required this.ageYears,
    required this.sex,
    required this.activityLevel,
    required this.goal,
    this.waterTargetMl,
    this.loggedKcal = 0,
    this.loggedProteinG = 0,
    this.loggedCarbsG = 0,
    this.loggedFatG = 0,
    this.loggedWaterMl = 0,
    this.loggedMeals = 0,
    this.day,
  });

  final double weightKg;
  final double heightCm;
  final int ageYears;

  /// male or female.
  final String sex;

  /// sedentary, light, moderate, active or very_active.
  final String activityLevel;

  /// lose, maintain or gain.
  final String goal;
  final double? waterTargetMl;

  final double loggedKcal;
  final double loggedProteinG;
  final double loggedCarbsG;
  final double loggedFatG;
  final double loggedWaterMl;
  final int loggedMeals;

  /// yyyy-mm-dd; the service uses today when it is missing.
  final String? day;

  Map<String, Object?> toJson() => <String, Object?>{
    'weight_kg': weightKg,
    'height_cm': heightCm,
    'age_years': ageYears,
    'sex': sex,
    'activity_level': activityLevel,
    'goal': goal,
    if (waterTargetMl != null) 'water_target_ml': waterTargetMl,
    'logged': <String, Object?>{
      'kcal': loggedKcal,
      'protein_g': loggedProteinG,
      'carbs_g': loggedCarbsG,
      'fat_g': loggedFatG,
      'water_ml': loggedWaterMl,
      'meals': loggedMeals,
    },
    if (day != null) 'day': day,
  };
}

/// The seam between the plan screen and the AI service.
abstract class DailyPlanRepository {
  Future<DailyPlan> plan(DailyPlanInput input);
}
