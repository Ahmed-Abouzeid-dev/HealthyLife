/// One blood-pressure reading, as the app stores it and as the API returns it.
class BloodPressureReading {
  const BloodPressureReading({
    required this.id,
    required this.systolic,
    required this.diastolic,
    required this.measuredAt,
    this.pulse,
    this.note,
  });

  /// Local id. A reading that came from the server keeps its own id here.
  final String id;
  final int systolic;
  final int diastolic;
  final int? pulse;
  final DateTime measuredAt;
  final String? note;

  /// "120/80".
  String get valueText => '$systolic/$diastolic';

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'systolic': systolic,
    'diastolic': diastolic,
    'pulse': pulse,
    'measuredAt': measuredAt.toIso8601String(),
    'note': note,
  };

  factory BloodPressureReading.fromJson(Map<String, dynamic> json) {
    final Object? at = json['measuredAt'];
    return BloodPressureReading(
      id: '${json['id'] ?? ''}',
      systolic: (json['systolic'] as num?)?.toInt() ?? 0,
      diastolic: (json['diastolic'] as num?)?.toInt() ?? 0,
      pulse: (json['pulse'] as num?)?.toInt(),
      measuredAt: at is String && at.isNotEmpty
          ? DateTime.parse(at)
          : DateTime.now(),
      note: json['note'] as String?,
    );
  }
}

/// When the sugar was measured: the API calls it the context.
enum BloodSugarContext { fasting, afterMeal, random }

extension BloodSugarContextWire on BloodSugarContext {
  /// The value `POST /api/blood-sugar` accepts.
  String get wire => switch (this) {
    BloodSugarContext.fasting => 'fasting',
    BloodSugarContext.afterMeal => 'afterMeal',
    BloodSugarContext.random => 'random',
  };

  String get arabic => switch (this) {
    BloodSugarContext.fasting => 'صائم',
    BloodSugarContext.afterMeal => 'بعد الأكل',
    BloodSugarContext.random => 'عشوائي',
  };

  String get english => switch (this) {
    BloodSugarContext.fasting => 'Fasting',
    BloodSugarContext.afterMeal => 'After a meal',
    BloodSugarContext.random => 'Random',
  };

  static BloodSugarContext fromWire(String? value) => switch (value) {
    'afterMeal' => BloodSugarContext.afterMeal,
    'random' => BloodSugarContext.random,
    _ => BloodSugarContext.fasting,
  };
}

/// The unit the app records and shows. The API accepts mg/dL and mmol/L; the
/// product decision is mg/dL, so nothing in the app ever writes the other one.
const String bloodSugarUnit = 'mg/dL';

/// One blood-sugar reading.
class BloodSugarReading {
  const BloodSugarReading({
    required this.id,
    required this.value,
    required this.context,
    required this.measuredAt,
    this.note,
    this.unit = bloodSugarUnit,
  });

  final String id;
  final double value;
  final String unit;
  final BloodSugarContext context;
  final DateTime measuredAt;
  final String? note;

  /// "96" for a whole number, "96.5" otherwise.
  String get valueText {
    final bool whole = value == value.roundToDouble();
    return whole ? value.toStringAsFixed(0) : value.toStringAsFixed(1);
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'value': value,
    'unit': unit,
    'context': context.wire,
    'measuredAt': measuredAt.toIso8601String(),
    'note': note,
  };

  factory BloodSugarReading.fromJson(Map<String, dynamic> json) {
    final Object? at = json['measuredAt'];
    final Object? unit = json['unit'];
    return BloodSugarReading(
      id: '${json['id'] ?? ''}',
      value: (json['value'] as num?)?.toDouble() ?? 0,
      unit: unit is String && unit.isNotEmpty ? unit : bloodSugarUnit,
      context: BloodSugarContextWire.fromWire(json['context'] as String?),
      measuredAt: at is String && at.isNotEmpty
          ? DateTime.parse(at)
          : DateTime.now(),
      note: json['note'] as String?,
    );
  }
}
