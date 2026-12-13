/// One dish the recognition service thinks is in the photo.
class FoodSuggestion {
  const FoodSuggestion({
    this.dishId = '',
    this.nameEn = '',
    this.nameAr = '',
    this.confidence,
    this.kcalPer100g,
  });

  final String dishId;
  final String nameEn;
  final String nameAr;
  final double? confidence;
  final double? kcalPer100g;

  String name({required bool arabic}) =>
      arabic && nameAr.isNotEmpty ? nameAr : nameEn;

  factory FoodSuggestion.fromJson(Map<String, dynamic> json) {
    String text(Object? value) => '${value ?? ''}'.trim();
    double? number(Object? value) => value is num
        ? value.toDouble()
        : double.tryParse(text(value));
    return FoodSuggestion(
      dishId: text(json['dish_id']),
      nameEn: text(json['name_en']),
      nameAr: text(json['name_ar']),
      confidence: number(json['confidence']),
      kcalPer100g: number(json['kcal_100g']),
    );
  }
}

/// The portion the service worked out for one dish, with its nutrition.
class FoodPortion {
  const FoodPortion({
    this.dishId = '',
    this.grams,
    this.caloriesKcal,
    this.proteinG,
    this.carbsG,
    this.fatG,
  });

  final String dishId;
  final double? grams;
  final double? caloriesKcal;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;

  factory FoodPortion.fromJson(Map<String, dynamic> json) {
    String text(Object? value) => '${value ?? ''}'.trim();
    double? number(Object? value) => value is num
        ? value.toDouble()
        : double.tryParse(text(value));
    final Object? nutrition = json['nutrition'];
    final Map<String, dynamic> values = nutrition is Map
        ? Map<String, dynamic>.from(nutrition)
        : const <String, dynamic>{};
    return FoodPortion(
      dishId: text(json['dish_id']),
      grams: number(json['grams']),
      caloriesKcal: number(values['kcal']) ?? number(json['kcal']),
      proteinG: number(values['protein_g']) ?? number(json['protein_g']),
      carbsG: number(values['carbs_g']) ?? number(json['carbs_g']),
      fatG: number(values['fat_g']) ?? number(json['fat_g']),
    );
  }
}
