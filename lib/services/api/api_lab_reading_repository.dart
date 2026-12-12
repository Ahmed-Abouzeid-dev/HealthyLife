import '../../models/lab_report.dart';
import '../lab_reading_repository.dart';
import 'api_client.dart';
import 'api_routes.dart';

/// Reads a lab report through the AI service.
///
/// The numbers are parsed on the server: typed text goes to
/// `POST /api/ai/v1/labs/read-text`, and a photo or PDF goes to
/// `POST /api/ai/v1/labs/read` as a multipart upload. The token travels with
/// the call, because the endpoint answers 401 without it.
class ApiLabReadingRepository implements LabReadingRepository {
  ApiLabReadingRepository({ApiClient? client}) : _client = client ?? ApiClient.shared;

  final ApiClient _client;

  @override
  Future<LabReport> readText({
    required String text,
    required String lang,
    required String sex,
  }) async {
    final ApiResponse response = await _client.post(
      ApiRoutes.labsReadText,
      body: <String, String>{'text': text, 'lang': lang, 'sex': sex},
      authenticated: true,
    );
    return LabReport.fromJson(response.json);
  }

  @override
  Future<LabReport> readFile({
    required List<int> bytes,
    required String fileName,
    required String lang,
    required String sex,
  }) async {
    final ApiResponse response = await _client.postMultipart(
      ApiRoutes.labsRead,
      bytes: bytes,
      fileName: fileName,
      fields: <String, String>{'lang': lang, 'sex': sex},
    );
    return LabReport.fromJson(response.json);
  }
}
