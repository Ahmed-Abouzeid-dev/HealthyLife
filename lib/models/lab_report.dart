/// One value the lab report reader understood.
class LabValue {
  const LabValue({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.value,
    required this.unit,
    required this.rangeText,
    required this.status,
    this.labelEn,
    this.labelAr,
  });

  final String id;
  final String nameEn;
  final String nameAr;
  final String value;
  final String unit;
  final String rangeText;

  /// `normal`, `low` or `high`, as the reader classified it.
  final String status;
  final String? labelEn;
  final String? labelAr;

  String get name => nameAr.isNotEmpty ? nameAr : nameEn;

  /// "11.2 g/dL".
  String get valueText => unit.isEmpty ? value : '$value $unit';

  factory LabValue.fromJson(Map<String, dynamic> json) {
    String text(Object? value) => '${value ?? ''}'.trim();
    return LabValue(
      id: text(json['id']),
      nameEn: text(json['name_en']),
      nameAr: text(json['name_ar']),
      value: text(json['value']),
      unit: text(json['unit']),
      rangeText: text(json['range_text']),
      status: text(json['status']).isEmpty ? 'normal' : text(json['status']),
      labelEn: text(json['label_en']).isEmpty ? null : text(json['label_en']),
      labelAr: text(json['label_ar']).isEmpty ? null : text(json['label_ar']),
    );
  }
}

/// What one read of a lab report returned.
class LabReport {
  const LabReport({
    required this.status,
    required this.source,
    required this.values,
    required this.readCount,
    required this.outOfRangeCount,
    this.summaryAr = '',
    this.summaryEn = '',
    this.nextStepsAr = '',
    this.nextStepsEn = '',
    this.disclaimerAr = '',
    this.disclaimerEn = '',
    this.notMedicalAdvice = true,
  });

  /// `ok`, `needs_text` or `empty`.
  final String status;

  /// `pdf`, `image` or `text`.
  final String source;
  final List<LabValue> values;
  final int readCount;
  final int outOfRangeCount;
  final String summaryAr;
  final String summaryEn;
  final String nextStepsAr;
  final String nextStepsEn;
  final String disclaimerAr;
  final String disclaimerEn;
  final bool notMedicalAdvice;

  bool get isOk => status == 'ok';

  /// The upload had no readable text: the screen asks for the numbers instead.
  bool get needsText => status == 'needs_text';

  bool get isEmpty => status == 'empty' || (isOk && values.isEmpty);

  int countWithStatus(String wanted) =>
      values.where((LabValue value) => value.status == wanted).length;

  factory LabReport.fromJson(Map<String, dynamic> json) {
    int number(Object? value) =>
        value is num ? value.toInt() : int.tryParse('${value ?? ''}') ?? 0;
    String text(Object? value) => '${value ?? ''}'.trim();

    final Object? rawValues = json['values'];
    final List<LabValue> values = rawValues is List
        ? rawValues
              .whereType<Map<Object?, Object?>>()
              .map(
                (Map<Object?, Object?> item) =>
                    LabValue.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList(growable: false)
        : const <LabValue>[];
    return LabReport(
      status: text(json['status']).isEmpty ? 'empty' : text(json['status']),
      source: text(json['source']),
      values: values,
      readCount: number(json['read_count']),
      outOfRangeCount: number(json['out_of_range_count']),
      summaryAr: text(json['summary_ar']),
      summaryEn: text(json['summary_en']),
      nextStepsAr: text(json['next_steps_ar']),
      nextStepsEn: text(json['next_steps_en']),
      disclaimerAr: text(json['disclaimer_ar']),
      disclaimerEn: text(json['disclaimer_en']),
      notMedicalAdvice: json['not_medical_advice'] as bool? ?? true,
    );
  }
}
