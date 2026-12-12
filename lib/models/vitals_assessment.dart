/// What the analyzer said about one or more readings.
class VitalsAssessment {
  const VitalsAssessment({
    required this.status,
    this.headlineAr = '',
    this.headlineEn = '',
    this.attentionAr = const <String>[],
    this.attentionEn = const <String>[],
    this.categoryKey = '',
    this.categoryAr = '',
    this.categoryEn = '',
    this.severity = '',
    this.summaryAr = '',
    this.summaryEn = '',
    this.needsDoctorNow = false,
  });

  final String status;
  final String headlineAr;
  final String headlineEn;
  final List<String> attentionAr;
  final List<String> attentionEn;

  /// The first metric's category, which is the reading that was asked about.
  final String categoryKey;
  final String categoryAr;
  final String categoryEn;
  final String severity;
  final String summaryAr;
  final String summaryEn;
  final bool needsDoctorNow;

  bool get isEmpty => status == 'empty' || (categoryAr.isEmpty && headlineAr.isEmpty);

  factory VitalsAssessment.fromJson(Map<String, dynamic> json) {
    String text(Object? value) => '${value ?? ''}'.trim();
    List<String> texts(Object? value) => value is List
        ? value
              .map((Object? item) => text(item))
              .where((String item) => item.isNotEmpty)
              .toList(growable: false)
        : const <String>[];

    final Object? metrics = json['metrics'];
    Map<String, dynamic>? first;
    if (metrics is List && metrics.isNotEmpty && metrics.first is Map) {
      first = Map<String, dynamic>.from(metrics.first as Map);
    }
    final Object? category = first?['category'];
    final Map<String, dynamic>? categoryMap = category is Map
        ? Map<String, dynamic>.from(category)
        : null;

    return VitalsAssessment(
      status: text(json['status']).isEmpty ? 'empty' : text(json['status']),
      headlineAr: text(json['headline_ar']),
      headlineEn: text(json['headline_en']),
      attentionAr: texts(json['attention_ar']),
      attentionEn: texts(json['attention_en']),
      categoryKey: text(categoryMap?['key']),
      categoryAr: text(categoryMap?['label_ar']),
      categoryEn: text(categoryMap?['label_en']),
      severity: text(categoryMap?['severity']),
      summaryAr: text(first?['summary_ar']),
      summaryEn: text(first?['summary_en']),
      needsDoctorNow: json['needs_doctor_now'] as bool? ?? false,
    );
  }
}
