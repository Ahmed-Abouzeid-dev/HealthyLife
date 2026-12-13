import '../models/vitals.dart';
import 'vitals_delete_outcome.dart';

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

  /// Deletes one reading from the account first, then from the device.
  Future<VitalsDeleteOutcome> deleteReading(String id);
}
