import '../models/vitals.dart';

/// Data boundary for blood-pressure readings.
///
/// The Health screens depend on this interface, so the backend implementation
/// can sit behind it without the UI knowing where the reading came from.
abstract class BloodPressureRepository {
  /// Newest reading first.
  Future<List<BloodPressureReading>> getReadings();

  Future<BloodPressureReading> addReading({
    required int systolic,
    required int diastolic,
    required DateTime measuredAt,
    int? pulse,
    String? note,
  });

  /// The newest reading, or null when nothing has been recorded yet.
  Future<BloodPressureReading?> getLatest();
}
