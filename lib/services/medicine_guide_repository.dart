import '../models/medicine_guide.dart';

/// The seam between the drug guide screen and the AI service.
abstract class MedicineGuideRepository {
  /// The options the guide lists for a symptom or a topic.
  Future<MedicineGuideResult> guide({
    required String query,
    required String lang,
  });

  /// The topics the guide covers, for the chips.
  Future<List<MedicineTopic>> topics();
}
