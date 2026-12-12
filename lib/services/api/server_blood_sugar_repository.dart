import '../../models/vitals.dart';
import '../blood_sugar_repository.dart';
import '../local_blood_sugar_repository.dart';
import 'api_client.dart';
import 'api_routes.dart';
import 'api_sync.dart';

/// Blood sugar, saved on the device and mirrored to the backend.
///
/// The unit is always mg/dL, which `LogBloodSugarDto` accepts, so nothing here
/// has to convert.
class ServerBloodSugarRepository implements BloodSugarRepository {
  ServerBloodSugarRepository({BloodSugarRepository? local, ApiSync? sync})
    : _local = local ?? LocalBloodSugarRepository(),
      _sync = sync ?? ApiSync.instance;

  final BloodSugarRepository _local;
  final ApiSync _sync;

  @override
  Future<List<BloodSugarReading>> getReadings() => _local.getReadings();

  @override
  Future<BloodSugarReading?> getLatest() => _local.getLatest();

  @override
  Future<BloodSugarReading> addReading({
    required double value,
    required BloodSugarContext context,
    required DateTime measuredAt,
    String? note,
  }) async {
    final BloodSugarReading reading = await _local.addReading(
      value: value,
      context: context,
      measuredAt: measuredAt,
      note: note,
    );
    await _sync.attempt(
      'sugar.add',
      (ApiClient client) => client.post(
        ApiRoutes.bloodSugar,
        body: <String, Object?>{
          'value': reading.value,
          'unit': reading.unit,
          'context': context.wire,
          'measuredAt': measuredAt.toUtc().toIso8601String(),
          if (reading.note != null) 'note': reading.note,
        },
        authenticated: true,
      ),
    );
    return reading;
  }
}
