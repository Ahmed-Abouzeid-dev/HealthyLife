import '../models/barcode_product.dart';

/// The seam between the barcode screen and the AI service's product lookup.
abstract class BarcodeLookupRepository {
  /// Looks one barcode up. Throws when the call itself failed, so the screen
  /// can tell a missing product from a dead connection.
  Future<BarcodeProduct> lookup({required String barcode, double? grams});
}
