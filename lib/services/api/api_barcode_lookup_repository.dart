import '../../models/barcode_product.dart';
import '../barcode_lookup_repository.dart';
import 'api_client.dart';
import 'api_routes.dart';

/// Talks to `POST /api/ai/v1/barcode/lookup` on the AI service.
class ApiBarcodeLookupRepository implements BarcodeLookupRepository {
  ApiBarcodeLookupRepository({ApiClient? client})
    : _client = client ?? ApiClient.shared;

  final ApiClient _client;

  @override
  Future<BarcodeProduct> lookup({required String barcode, double? grams}) async {
    final ApiResponse response = await _client.post(
      ApiRoutes.barcodeLookup,
      body: <String, Object?>{
        'barcode': barcode,
        if (grams != null) 'grams': grams,
      },
      authenticated: true,
    );
    return BarcodeProduct.fromJson(response.json);
  }
}
