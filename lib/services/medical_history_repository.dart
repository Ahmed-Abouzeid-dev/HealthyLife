import '../models/medical_history.dart';

/// Data boundary for the medical history.
///
/// The whole history is read and written as one object, which is the shape the
/// API uses: `PUT /api/medical-history` replaces it.
abstract class MedicalHistoryRepository {
  Future<MedicalHistory> getHistory();

  Future<void> save(MedicalHistory history);
}
