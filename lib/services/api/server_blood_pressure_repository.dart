import '../../models/vitals.dart';
import '../blood_pressure_repository.dart';
import '../local_blood_pressure_repository.dart';
import '../app_feedback.dart';
import '../vitals_delete_outcome.dart';
import 'api_client.dart';
import 'api_exception.dart';
import 'api_routes.dart';
import 'api_sync.dart';

/// Blood pressure, saved on the device and mirrored to the backend.
///
/// A reading is written to the device first, then posted to
/// `POST /api/blood-pressure`. The device stays what the screen reads, so the
/// reading is on screen even when the send fails.
///
/// A delete asks the account first (`DELETE /api/blood-pressure/{id}`), and
/// only removes the reading from the device when the account says it is gone:
/// the row id comes from the account's own list, matched to the reading by the
/// moment it was measured.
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

  @override
  Future<VitalsDeleteOutcome> deleteReading(String id) async {
    BloodPressureReading? reading;
    for (final BloodPressureReading row in await _local.getReadings()) {
      if (row.id == id) reading = row;
    }
    if (reading == null) return VitalsDeleteOutcome.deleted;
    if (!_sync.isSignedIn) {
      await _local.deleteReading(id);
      return VitalsDeleteOutcome.deleted;
    }
    final int? serverId = await _serverIdFor(reading);
    if (serverId == null) {
      // The account never took this reading, so there is nothing to ask it.
      await _local.deleteReading(id);
      return VitalsDeleteOutcome.deleted;
    }
    try {
      final ApiResponse response = await _sync.client.delete(
        ApiRoutes.bloodPressureEntry(serverId),
        authenticated: true,
      );
      if (response.json['data'] == true) {
        await _local.deleteReading(id);
        return VitalsDeleteOutcome.deleted;
      }
      return VitalsDeleteOutcome.failed;
    } on ApiException catch (error) {
      // 400 is the account saying the row is not there: already gone, so the
      // device forgets it too.
      if (error.statusCode == 400) {
        await _local.deleteReading(id);
        return VitalsDeleteOutcome.notFound;
      }
      AppLog.warn(
        'lib/services/api/server_blood_pressure_repository.dart',
        error,
      );
      return VitalsDeleteOutcome.failed;
    }
  }

  /// The row id on the account for this reading, matched by the moment it was
  /// measured and its two numbers.
  Future<int?> _serverIdFor(BloodPressureReading reading) async {
    final ApiResponse? response = await _sync.attemptValue(
      'pressure.rows',
      (ApiClient client) => client.get(
        ApiRoutes.bloodPressure,
        authenticated: true,
      ),
    );
    final Object? body = response?.body;
    final Object? data = body is Map ? body['data'] : body;
    if (data is! List) return null;
    for (final Object? row in data) {
      if (row is! Map) continue;
      final Object? id = row['id'];
      final Object? systolic = row['systolic'];
      final Object? diastolic = row['diastolic'];
      final Object? measuredAt = row['measuredAt'];
      if (id is! num || systolic is! num || diastolic is! num) continue;
      if (measuredAt is! String) continue;
      final DateTime? at = DateTime.tryParse(measuredAt);
      if (at == null) continue;
      final bool sameMoment =
          at.toUtc().difference(reading.measuredAt.toUtc()).inSeconds.abs() <= 1;
      if (sameMoment &&
          systolic.toInt() == reading.systolic &&
          diastolic.toInt() == reading.diastolic) {
        return id.toInt();
      }
    }
    return null;
  }
}
