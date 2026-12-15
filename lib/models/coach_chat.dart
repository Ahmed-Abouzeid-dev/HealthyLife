/// One message in the coach conversation.
class CoachMessage {
  const CoachMessage({
    required this.fromCoach,
    required this.text,
    this.note,
  });

  final bool fromCoach;
  final String text;

  /// A line the service asked to be shown with the answer: its disclaimer or
  /// a caution. Shown small under the reply, and never mixed into the words.
  final String? note;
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
  const CoachReply({
    this.reply = '',
    this.blocked = false,
    this.waterTargetLiters,
    this.waterTargetRangeL,
    this.cautions = const <String>[],
    this.disclaimers = const <String>[],
  });

  final String reply;

  /// The daily water target the service worked out from the profile while
  /// answering, when it says so. Null means the reply carried none, and the
  /// screen shows no line for it.
  final double? waterTargetLiters;

  /// The low and high end of the target when the service sends a range.
  final List<double>? waterTargetRangeL;

  /// What the service wants said alongside the answer: a caution about the
  /// person's own numbers, and the standing disclaimer.
  final List<String> cautions;
  final List<String> disclaimers;

  /// The one line to show under the reply, if the service sent any.
  String? get note {
    final List<String> lines = <String>[...cautions, ...disclaimers];
    return lines.isEmpty ? null : lines.join(' ');
  }

  /// The coach refused to continue this conversation. The screen shows the
  /// reply and stops taking more messages.
  final bool blocked;

  factory CoachReply.fromJson(Map<String, dynamic> json) {
    String text(Object? value) => '${value ?? ''}'.trim();
    // `grounding.water_target` is a number of litres, or an object that
    // carries one; anything else is treated as not there.
    double? target;
    List<double>? range;
    final Object? grounding = json['grounding'];
    if (grounding is Map) {
      final Object? raw = grounding['water_target'];
      if (raw is num) {
        target = raw.toDouble();
      } else if (raw is Map) {
        final Object? rawRange = raw['range_l'];
        if (rawRange is List && rawRange.length >= 2) {
          final double? low = _num(rawRange[0]);
          final double? high = _num(rawRange[1]);
          if (low != null && high != null) range = <double>[low, high];
        }
        for (final String key in <String>[
          // What the service really sends in `grounding.water_target`.
          'drinking_water_l',
          'total_water_l',
          // Older and neighbouring shapes, kept so a change upstream does not
          // silently empty the line.
          'liters',
          'liters_per_day',
          'total_water_target_liters_day',
          'predicted_plain_water_intake_liters_day',
        ]) {
          final Object? value = raw[key];
          if (value is num) {
            target = value.toDouble();
            break;
          }
        }
      }
    }
    List<String> texts(Object? value) => value is List
        ? (value as List<Object?>)
              .map((Object? item) => text(item))
              .where((String item) => item.isNotEmpty)
              .toList(growable: false)
        : const <String>[];

    return CoachReply(
      reply: text(json['reply']),
      blocked: json['blocked'] as bool? ?? false,
      waterTargetLiters: target,
      waterTargetRangeL: range,
      cautions: texts(json['cautions']),
      disclaimers: texts(json['disclaimers']),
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

/// A number the service sent, or null when the value is not one.
double? _num(Object? value) => value is num
    ? value.toDouble()
    : double.tryParse('${value ?? ''}'.trim());
