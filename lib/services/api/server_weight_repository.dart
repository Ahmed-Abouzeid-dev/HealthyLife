import '../../models/weight_entry.dart';
import '../app_feedback.dart';
import '../local_weight_repository.dart';
import '../weight_repository.dart';
import 'api_client.dart';
import 'api_routes.dart';
import 'api_sync.dart';

/// Body weight, saved on the device and mirrored to the backend.
///
/// Each new measurement is also posted to `POST /api/weight` when someone is
/// signed in. The device stays the source of truth for the graph, the history
/// and the target weight.
///
/// An edit and a delete go to `PUT` and `DELETE /api/weight/{id}` once the
/// account has a row for the measurement. The account lists its rows back with
/// their ids, so a measurement the device holds is matched to its row by the
/// day and the kilograms; one that has no row yet stays on the device.
///
/// What the API still cannot take: the target weight, and the day a
/// measurement belongs to (`LogWeightDto` carries the kilograms only).
class ServerWeightRepository implements WeightRepository {
  ServerWeightRepository({WeightRepository? local, ApiSync? sync})
    : _local = local ?? LocalWeightRepository(),
      _sync = sync ?? ApiSync.instance;

  /// The range `LogWeightDto` accepts.
  static const double minWeightKg = 30;
  static const double maxWeightKg = 300;

  final WeightRepository _local;
  final ApiSync _sync;

  @override
  Future<List<WeightEntry>> getEntries() => _local.getEntries();

  @override
  Future<WeightEntry> addEntry({
    required double weightKg,
    required DateTime recordedAt,
  }) async {
    final WeightEntry entry = await _local.addEntry(
      weightKg: weightKg,
      recordedAt: recordedAt,
    );
    if (weightKg < minWeightKg || weightKg > maxWeightKg) {
      AppLog.warn(
        'lib/services/api/server_weight_repository.dart',
        'weight outside the API range, kept on the device',
      );
      return entry;
    }
    await _sync.attempt(
      'weight.add',
      (ApiClient client) => client.post(
        ApiRoutes.weight,
        body: <String, double>{'weightKg': weightKg},
        authenticated: true,
      ),
    );
    return entry;
  }

  @override
  Future<void> updateEntry(WeightEntry entry) async {
    // The row on the account is found from what the device had before the
    // edit, so the old kilograms and the day are what identify it.
    final WeightEntry? before = await _localEntry(entry.id);
    final int? id = await _serverIdFor(before ?? entry);
    if (id != null) {
      await _sync.attempt(
        'weight.update',
        (ApiClient client) => client.put(
          ApiRoutes.weightEntry(id),
          body: <String, double>{'weightKg': entry.weightKg},
          authenticated: true,
        ),
      );
    }
    await _local.updateEntry(entry.copyWith(serverId: id));
  }

  @override
  Future<void> deleteEntry(String id) async {
    final WeightEntry? entry = await _localEntry(id);
    if (entry != null) {
      final int? serverId = await _serverIdFor(entry);
      if (serverId != null) {
        await _sync.attempt(
          'weight.delete',
          (ApiClient client) => client.delete(
            ApiRoutes.weightEntry(serverId),
            authenticated: true,
          ),
        );
      }
    }
    await _local.deleteEntry(id);
  }

  /// The measurement as the device has it, before a change is made.
  Future<WeightEntry?> _localEntry(String id) async {
    for (final WeightEntry entry in await _local.getEntries()) {
      if (entry.id == id) return entry;
    }
    return null;
  }

  /// The row id on the account for this measurement: the one already known, or
  /// the one the account lists for the same day and the same kilograms.
  Future<int?> _serverIdFor(WeightEntry entry) async {
    if (entry.serverId != null) return entry.serverId;
    final ApiResponse? response = await _sync.attemptValue(
      'weight.rows',
      (ApiClient client) => client.get(ApiRoutes.weight, authenticated: true),
    );
    final Object? body = response?.body;
    final Object? data = body is Map ? body['data'] : body;
    if (data is! List) return null;
    for (final Object? row in data) {
      if (row is! Map) continue;
      final Object? id = row['id'];
      final Object? kg = row['weightKg'];
      final Object? day = row['recordedAt'];
      if (id is! num || kg is! num || day is! String) continue;
      final DateTime? recordedAt = DateTime.tryParse(day);
      if (recordedAt == null) continue;
      final bool sameDay = weightSameDay(recordedAt.toLocal(), entry.recordedAt);
      if (sameDay && (kg.toDouble() - entry.weightKg).abs() < 0.05) {
        return id.toInt();
      }
    }
    return null;
  }

  @override
  Future<double?> getTargetWeightKg() => _local.getTargetWeightKg();

  @override
  Future<void> setTargetWeightKg(double? targetKg) =>
      _local.setTargetWeightKg(targetKg);
}
