import '../models/vitals.dart';

/// Data boundary for blood-sugar readings.
abstract class BloodSugarRepository {
  /// Newest reading first.
  Future<List<BloodSugarReading>> getReadings();

  Future<BloodSugarReading> addReading({
    required double value,
    required BloodSugarContext context,
    required DateTime measuredAt,
    String? note,
  });

  Future<BloodSugarReading?> getLatest();
}
