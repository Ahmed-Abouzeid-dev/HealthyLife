import '../../models/vitals.dart';
import '../blood_pressure_repository.dart';
import '../local_blood_pressure_repository.dart';
import 'api_client.dart';
import 'api_routes.dart';
import 'api_sync.dart';

/// Blood pressure, saved on the device and mirrored to the backend.
///
/// A reading is written to the device first, then posted to
/// `POST /api/blood-pressure`. The device stays what the screen reads, so the
/// reading is on screen even when the send fails.
///
/// The API has no delete for a reading, so the repository does not offer one:
/// a reading that reached the server stays there.
class ServerBloodPressureRepository implements BloodPressureRepository {
  ServerBloodPressureRepository({
    BloodPressureRepository? local,
    ApiSync? sync,
  }) : _local = local ?? LocalBloodPressureRepository(),
       _sync = sync ?? ApiSync.instance;

  final BloodPressureRepository _local;
  final ApiSync _sync;

  @override
  Future<List<BloodPressureReading>> getReadings() => _local.getReadings();

  @override
  Future<BloodPressureReading?> getLatest() => _local.getLatest();

  @override
  Future<BloodPressureReading> addReading({
    required int systolic,
    required int diastolic,
    required DateTime measuredAt,
    int? pulse,
    String? note,
  }) async {
    final BloodPressureReading reading = await _local.addReading(
      systolic: systolic,
      diastolic: diastolic,
      measuredAt: measuredAt,
      pulse: pulse,
      note: note,
    );
    await _sync.attempt(
      'pressure.add',
      (ApiClient client) => client.post(
        ApiRoutes.bloodPressure,
        body: <String, Object?>{
          'systolic': systolic,
          'diastolic': diastolic,
          'measuredAt': measuredAt.toUtc().toIso8601String(),
          if (pulse != null) 'pulse': pulse,
          if (reading.note != null) 'note': reading.note,
        },
        authenticated: true,
      ),
    );
    return reading;
  }
}
