import '../models/vitals_assessment.dart';

/// One reading as the analyzer takes it.
class VitalReadingInput {
  const VitalReadingInput.pressure({
    required this.date,
    required int this.systolic,
    required int this.diastolic,
  }) : kind = 'blood_pressure',
       value = null,
       context = null;

  const VitalReadingInput.sugar({
    required this.date,
    required double this.value,
    required String this.context,
  }) : kind = 'blood_sugar',
       systolic = null,
       diastolic = null;

  const VitalReadingInput.weight({required this.date, required double this.value})
    : kind = 'weight',
      systolic = null,
      diastolic = null,
      context = null;

  final String kind;
  final DateTime date;
  final int? systolic;
  final int? diastolic;
  final double? value;
  final String? context;

  Map<String, Object?> toJson() => <String, Object?>{
    'kind': kind,
    'date': '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}',
    if (systolic != null) 'systolic': systolic,
    if (diastolic != null) 'diastolic': diastolic,
    if (value != null) 'value': value,
    if (context != null) 'context': context,
  };
}

/// The seam between the measurements screen and the analyzer.
abstract class VitalsAnalyzer {
  Future<VitalsAssessment> analyze({
    required List<VitalReadingInput> readings,
    required String lang,
    int? heightCm,
    String? goal,
  });
}
