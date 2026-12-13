/// One message in the coach conversation.
class CoachMessage {
  const CoachMessage({required this.fromCoach, required this.text});

  final bool fromCoach;
  final String text;
}

/// One earlier turn, sent so a follow-up like "help me" has something to sit
/// next to. The service takes at most 20.
class CoachHistoryTurn {
  const CoachHistoryTurn({required this.fromCoach, required this.text});

  final bool fromCoach;
  final String text;

  Map<String, Object?> toJson() => <String, Object?>{
    'role': fromCoach ? 'assistant' : 'user',
    'content': text,
  };
}

/// What the coach says when the chat screen opens.
class CoachWelcome {
  const CoachWelcome({this.greeting = '', this.suggestions = const <String>[]});

  final String greeting;
  final List<String> suggestions;

  factory CoachWelcome.fromJson(Map<String, dynamic> json) {
    String text(Object? value) => '${value ?? ''}'.trim();
    return CoachWelcome(
      greeting: text(json['greeting']),
      suggestions: json['suggestions'] is List
          ? (json['suggestions'] as List<Object?>)
                .map((Object? item) => text(item))
                .where((String item) => item.isNotEmpty)
                .take(6)
                .toList(growable: false)
          : const <String>[],
    );
  }
}

/// One answer from the coach.
class CoachReply {
  const CoachReply({this.reply = '', this.blocked = false});

  final String reply;

  /// The coach refused to continue this conversation. The screen shows the
  /// reply and stops taking more messages.
  final bool blocked;

  factory CoachReply.fromJson(Map<String, dynamic> json) {
    String text(Object? value) => '${value ?? ''}'.trim();
    return CoachReply(
      reply: text(json['reply']),
      blocked: json['blocked'] as bool? ?? false,
    );
  }
}

/// The user's own numbers, as the dashboard reports them. Every field is
/// nullable so a missing value is left out instead of guessed.
class CoachProfile {
  const CoachProfile({
    this.weightKg,
    this.heightCm,
    this.ageYears,
    this.sex,
  });

  final double? weightKg;
  final double? heightCm;
  final int? ageYears;
  final String? sex;

  bool get isEmpty =>
      weightKg == null && heightCm == null && ageYears == null && sex == null;

  Map<String, Object?> toJson() => <String, Object?>{
    if (weightKg != null) 'weight_kg': weightKg,
    if (heightCm != null) 'height_cm': heightCm,
    if (ageYears != null) 'age_years': ageYears,
    if (sex != null && sex!.isNotEmpty) 'sex': sex,
  };
}

/// Today's snapshot, built from `GET /api/Dashboard`.
class CoachToday {
  const CoachToday({
    required this.date,
    this.waterMl,
    this.waterGoalMl,
    this.caloriesConsumed,
    this.caloriesTarget,
    this.meals,
  });

  final String date;
  final double? waterMl;
  final double? waterGoalMl;
  final double? caloriesConsumed;
  final double? caloriesTarget;
  final int? meals;

  Map<String, Object?> toJson() => <String, Object?>{
    'date': date,
    'water_ml': waterMl,
    'water_goal_ml': waterGoalMl,
    'calories_consumed': caloriesConsumed,
    'calories_target': caloriesTarget,
    'meals': meals,
  };

  /// Reads the dashboard body the backend returns: `{ data: {...} }`.
  static CoachToday? fromDashboard(Map<String, dynamic> body) {
    final Object? data = body['data'] is Map ? body['data'] : body;
    if (data is! Map) return null;
    final Map<String, dynamic> root = Map<String, dynamic>.from(data);
    final Object? water = root['water'];
    final Object? nutrition = root['nutrition'];
    final Map<String, dynamic> waterMap = water is Map
        ? Map<String, dynamic>.from(water)
        : const <String, dynamic>{};
    final Map<String, dynamic> foodMap = nutrition is Map
        ? Map<String, dynamic>.from(nutrition)
        : const <String, dynamic>{};

    double? number(Object? value) =>
        value is num ? value.toDouble() : double.tryParse('${value ?? ''}');
    final String date = '${root['date'] ?? ''}'.trim();
    if (date.isEmpty) return null;

    return CoachToday(
      date: date,
      waterMl: number(waterMap['consumedMl']),
      waterGoalMl: number(waterMap['dailyGoalMl']),
      caloriesConsumed: number(foodMap['consumedCalories']),
      caloriesTarget: number(foodMap['targetCalories']),
      meals: foodMap['entriesCount'] is num
          ? (foodMap['entriesCount'] as num).toInt()
          : null,
    );
  }
}
