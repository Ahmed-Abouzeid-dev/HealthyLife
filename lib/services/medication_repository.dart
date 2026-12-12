import '../models/medication.dart';

/// Data boundary for medications and the doses taken from them.
abstract class MedicationRepository {
  /// Newest first.
  Future<List<Medication>> getMedications();

  Future<Medication> addMedication({
    required String name,
    required String dose,
    required List<String> times,
    String? note,
    bool remind = true,
  });

  Future<void> updateMedication(Medication medication);

  Future<void> deleteMedication(String id);

  /// Marks the [time] dose of [medicationId] on [date] as taken.
  Future<void> logDose({
    required String medicationId,
    required DateTime date,
    required String time,
  });
}
