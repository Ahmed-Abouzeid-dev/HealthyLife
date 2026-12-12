/// The day's plan as the AI service answers it: what is left, and one dish
/// that closes the gap. Every number comes from the service or from the log.
class DailyPlan {
  const DailyPlan({
    required this.day,
    required this.hasLog,
    this.loggedKcal = 0,
    this.loggedProteinG = 0,
    this.loggedCarbsG = 0,
    this.loggedFatG = 0,
    this.loggedWaterMl = 0,
    this.loggedMeals = 0,
    this.targetKcal = 0,
    this.targetProteinG = 0,
    this.targetCarbsG = 0,
    this.targetFatG = 0,
    this.targetFiberG = 0,
    this.bmi,
    this.bmiCategory = '',
    this.remainingKcal,
    this.remainingProteinG,
    this.remainingCarbsG,
    this.remainingFatG,
    this.remainingWaterMl,
    this.suggestionNameAr = '',
    this.suggestionNameEn = '',
    this.suggestionGrams = 0,
    this.suggestionReasonAr = '',
    this.suggestionReasonEn = '',
    this.messageAr = '',
    this.messageEn = '',
    this.disclaimer = '',
  });

  final String day;
  final bool hasLog;

  final double loggedKcal;
  final double loggedProteinG;
  final double loggedCarbsG;
  final double loggedFatG;
  final double loggedWaterMl;
  final int loggedMeals;

  final double targetKcal;
  final double targetProteinG;
  final double targetCarbsG;
  final double targetFatG;
  final double targetFiberG;
  final double? bmi;
  final String bmiCategory;

  /// Null when nothing is logged yet: the service sends no gap for an empty day.
  final double? remainingKcal;
  final double? remainingProteinG;
  final double? remainingCarbsG;
  final double? remainingFatG;
  final double? remainingWaterMl;

  final String suggestionNameAr;
  final String suggestionNameEn;
  final double suggestionGrams;
  final String suggestionReasonAr;
  final String suggestionReasonEn;

  final String messageAr;
  final String messageEn;
  final String disclaimer;

  bool get hasSuggestion => suggestionNameAr.isNotEmpty || suggestionNameEn.isNotEmpty;

  String suggestionName({required bool arabic}) {
    if (arabic && suggestionNameAr.isNotEmpty) return suggestionNameAr;
    if (suggestionNameEn.isNotEmpty) return suggestionNameEn;
    return suggestionNameAr;
  }

  String suggestionReason({required bool arabic}) =>
      arabic ? suggestionReasonAr : suggestionReasonEn;

  String message({required bool arabic}) => arabic ? messageAr : messageEn;

  factory DailyPlan.fromJson(Map<String, dynamic> json) {
    String text(Object? value) => '${value ?? ''}'.trim();
    double number(Object? value) =>
        value is num ? value.toDouble() : double.tryParse(text(value)) ?? 0;
    double? maybe(Object? value) =>
        value is num ? value.toDouble() : double.tryParse(text(value));

    Map<String, dynamic> map(Object? value) =>
        value is Map ? Map<String, dynamic>.from(value) : const <String, dynamic>{};

    final Map<String, dynamic> logged = map(json['logged']);
    final Map<String, dynamic> targets = map(json['targets']);
    final Object? remainingRaw = json['remaining'];
    final Map<String, dynamic> remaining = map(remainingRaw);
    final Map<String, dynamic> suggestion = map(json['suggestion']);

    return DailyPlan(
      day: text(json['day']),
      hasLog: json['has_log'] as bool? ?? false,
      loggedKcal: number(logged['kcal']),
      loggedProteinG: number(logged['protein_g']),
      loggedCarbsG: number(logged['carbs_g']),
      loggedFatG: number(logged['fat_g']),
      loggedWaterMl: number(logged['water_ml']),
      loggedMeals: logged['meals'] is num ? (logged['meals'] as num).toInt() : 0,
      targetKcal: number(targets['target_kcal']),
      targetProteinG: number(targets['protein_g']),
      targetCarbsG: number(targets['carbs_g']),
      targetFatG: number(targets['fat_g']),
      targetFiberG: number(targets['fiber_g']),
      bmi: maybe(targets['bmi']),
      bmiCategory: text(targets['bmi_category']),
      remainingKcal: remainingRaw == null ? null : number(remaining['kcal']),
      remainingProteinG: remainingRaw == null ? null : number(remaining['protein_g']),
      remainingCarbsG: remainingRaw == null ? null : number(remaining['carbs_g']),
      remainingFatG: remainingRaw == null ? null : number(remaining['fat_g']),
      remainingWaterMl: remainingRaw == null ? null : maybe(remaining['water_ml']),
      suggestionNameAr: text(suggestion['name_ar']),
      suggestionNameEn: text(suggestion['name_en']),
      suggestionGrams: number(suggestion['grams']),
      suggestionReasonAr: text(suggestion['reason_ar']),
      suggestionReasonEn: text(suggestion['reason_en']),
      messageAr: text(json['message_ar']),
      messageEn: text(json['message_en']),
      disclaimer: text(json['disclaimer']),
    );
  }
}
