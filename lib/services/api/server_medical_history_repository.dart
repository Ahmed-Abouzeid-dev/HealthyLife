import '../../models/medical_history.dart';
import '../local_medical_history_repository.dart';
import '../medical_history_repository.dart';
import 'api_client.dart';
import 'api_routes.dart';
import 'api_sync.dart';

/// The medical history, saved on the device and mirrored to the backend.
///
/// `PUT /api/medical-history` replaces the whole history, so every save sends
/// all four lists, including the empty ones.
class ServerMedicalHistoryRepository implements MedicalHistoryRepository {
  ServerMedicalHistoryRepository({
    MedicalHistoryRepository? local,
    ApiSync? sync,
  }) : _local = local ?? LocalMedicalHistoryRepository(),
       _sync = sync ?? ApiSync.instance;

  final MedicalHistoryRepository _local;
  final ApiSync _sync;

  @override
  Future<MedicalHistory> getHistory() => _local.getHistory();

  @override
  Future<void> save(MedicalHistory history) async {
    await _local.save(history);
    await _sync.attempt(
      'history.save',
      (ApiClient client) => client.put(
        ApiRoutes.medicalHistory,
        body: history.toJson(),
        authenticated: true,
      ),
    );
  }
}
