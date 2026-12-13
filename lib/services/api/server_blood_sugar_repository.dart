import '../../models/vitals.dart';
import '../blood_sugar_repository.dart';
import '../local_blood_sugar_repository.dart';
import '../app_feedback.dart';
import '../vitals_delete_outcome.dart';
import 'api_client.dart';
import 'api_exception.dart';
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

  @override
  Future<VitalsDeleteOutcome> deleteReading(String id) async {
    BloodSugarReading? reading;
    for (final BloodSugarReading row in await _local.getReadings()) {
      if (row.id == id) reading = row;
    }
    if (reading == null) return VitalsDeleteOutcome.deleted;
    if (!_sync.isSignedIn) {
      await _local.deleteReading(id);
      return VitalsDeleteOutcome.deleted;
    }
    final int? serverId = await _serverIdFor(reading);
    if (serverId == null) {
      await _local.deleteReading(id);
      return VitalsDeleteOutcome.deleted;
    }
    try {
      final ApiResponse response = await _sync.client.delete(
        ApiRoutes.bloodSugarEntry(serverId),
        authenticated: true,
      );
      if (response.json['data'] == true) {
        await _local.deleteReading(id);
        return VitalsDeleteOutcome.deleted;
      }
      return VitalsDeleteOutcome.failed;
    } on ApiException catch (error) {
      if (error.statusCode == 400) {
        await _local.deleteReading(id);
        return VitalsDeleteOutcome.notFound;
      }
      AppLog.warn('lib/services/api/server_blood_sugar_repository.dart', error);
      return VitalsDeleteOutcome.failed;
    }
  }

  /// The row id on the account for this reading, matched by the moment it was
  /// measured and its value.
  Future<int?> _serverIdFor(BloodSugarReading reading) async {
    final ApiResponse? response = await _sync.attemptValue(
      'sugar.rows',
      (ApiClient client) => client.get(
        ApiRoutes.bloodSugar,
        authenticated: true,
      ),
    );
    final Object? body = response?.body;
    final Object? data = body is Map ? body['data'] : body;
    if (data is! List) return null;
    for (final Object? row in data) {
      if (row is! Map) continue;
      final Object? id = row['id'];
      final Object? value = row['value'];
      final Object? measuredAt = row['measuredAt'];
      if (id is! num || value is! num || measuredAt is! String) continue;
      final DateTime? at = DateTime.tryParse(measuredAt);
      if (at == null) continue;
      final bool sameMoment =
          at.toUtc().difference(reading.measuredAt.toUtc()).inSeconds.abs() <= 1;
      if (sameMoment && (value.toDouble() - reading.value).abs() < 0.05) {
        return id.toInt();
      }
    }
    return null;
  }
}
