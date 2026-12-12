import '../models/lab_report.dart';

/// The seam for reading a lab report, so the screen does not know whether the
/// numbers came from a file or from the keyboard.
abstract class LabReadingRepository {
  /// Reads typed values.
  Future<LabReport> readText({
    required String text,
    required String lang,
    required String sex,
  });

  /// Reads a photo or a PDF of the report.
  Future<LabReport> readFile({
    required List<int> bytes,
    required String fileName,
    required String lang,
    required String sex,
  });
}
