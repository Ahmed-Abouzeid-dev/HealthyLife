import '../../models/medication.dart';
import '../app_feedback.dart';
import '../local_medication_repository.dart';
import '../medication_repository.dart';
import 'api_client.dart';
import 'api_routes.dart';
import 'api_sync.dart';
import 'sync_id_map.dart';

/// Medications and doses, saved on the device and mirrored to the backend.
///
/// The device is what the screen reads; the API is the copy that follows. A
/// medication is created with `POST /api/medications`, edited with `PUT
/// /api/medications/{id}` and removed with `DELETE /api/medications/{id}`, and
/// a dose is marked with `POST /api/medications/{id}/doses`.
///
/// The id the server gives a medication is remembered, so a delete or an edit
/// reaches the right row. When the server never accepted the medication, the
/// device row is still removed, and there is nothing to send.
class ServerMedicationRepository implements MedicationRepository {
  ServerMedicationRepository({
    MedicationRepository? local,
    ApiSync? sync,
    SyncIdMap? ids,
  }) : _local = local ?? LocalMedicationRepository(),
       _syncOverride = sync,
       _idsOverride = ids;

  final MedicationRepository _local;
  final ApiSync? _syncOverride;
  final SyncIdMap? _idsOverride;

  ApiSync get _sync => _syncOverride ?? ApiSync.instance;

  @override
  Future<List<Medication>> getMedications() => _local.getMedications();

  @override
  Future<Medication> addMedication({
    required String name,
    required String dose,
    required List<String> times,
    String? note,
    bool remind = true,
  }) async {
    final Medication medication = await _local.addMedication(
      name: name,
      dose: dose,
      times: times,
      note: note,
      remind: remind,
    );
    final SyncIdMap ids = await _loadIds();
    await _sync.attempt('medication.add', (ApiClient client) async {
      final ApiResponse response = await client.post(
        ApiRoutes.medications,
        body: <String, Object?>{
          'name': medication.name,
          'dose': medication.dose,
          'times': medication.times,
          'remind': medication.remind,
          if (medication.note != null) 'note': medication.note,
        },
        authenticated: true,
      );
      final Object? data = response.json['data'];
      final Object? id = data is Map ? data['id'] : null;
      if (id != null) {
        ids.link('medication', '$id', medication.id);
        await ids.save();
      }
    });
    return medication;
  }

  @override
  Future<void> updateMedication(Medication medication) async {
    await _local.updateMedication(medication);
    final SyncIdMap ids = await _loadIds();
    final String? serverId = ids.serverId('medication', medication.id);
    final int? parsed = serverId == null ? null : int.tryParse(serverId);
    if (parsed == null) return;
    await _sync.attempt(
      'medication.update',
      (ApiClient client) => client.put(
        ApiRoutes.medication(parsed),
        body: <String, Object?>{
          'name': medication.name,
          'dose': medication.dose,
          'times': medication.times,
          'remind': medication.remind,
          if (medication.note != null) 'note': medication.note,
        },
        authenticated: true,
      ),
    );
  }

  @override
  Future<void> deleteMedication(String id) async {
    await _local.deleteMedication(id);
    final SyncIdMap ids = await _loadIds();
    final String? serverId = ids.serverId('medication', id);
    final int? parsed = serverId == null ? null : int.tryParse(serverId);
    if (parsed == null) return;
    await _sync.attempt(
      'medication.delete',
      (ApiClient client) =>
          client.delete(ApiRoutes.medication(parsed), authenticated: true),
    );
    ids.unlink('medication', id);
    await ids.save();
  }

  @override
  Future<void> logDose({
    required String medicationId,
    required DateTime date,
    required String time,
  }) async {
    await _local.logDose(
      medicationId: medicationId,
      date: date,
      time: time,
    );
    final SyncIdMap ids = await _loadIds();
    final String? serverId = ids.serverId('medication', medicationId);
    final int? parsed = serverId == null ? null : int.tryParse(serverId);
    if (parsed == null) {
      AppLog.warn(
        'lib/services/api/server_medication_repository.dart',
        'dose kept on the device: the medication has no server id',
      );
      return;
    }
    await _sync.attempt(
      'medication.dose',
      (ApiClient client) => client.post(
        ApiRoutes.medicationDoses(parsed),
        body: <String, Object?>{
          'date': DateTime(date.year, date.month, date.day)
              .toUtc()
              .toIso8601String(),
          'time': time,
        },
        authenticated: true,
      ),
    );
  }

  Future<SyncIdMap> _loadIds() async => _idsOverride ?? SyncIdMap.load();
}
