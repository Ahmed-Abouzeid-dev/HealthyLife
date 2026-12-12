/// What the barcode lookup found for one product.
///
/// A barcode is exact, so there is no confidence to weigh: either the product
/// is in the database or it is not. Its label may still be missing fields, and
/// those are reported instead of filled in.
class BarcodeProduct {
  const BarcodeProduct({
    required this.status,
    this.barcode = '',
    this.name = '',
    this.nameAr = '',
    this.brands = const <String>[],
    this.grams = 0,
    this.portionBasis = '',
    this.kcal = 0,
    this.proteinG = 0,
    this.carbsG = 0,
    this.fatG = 0,
    this.sugarG = 0,
    this.sodiumMg = 0,
    this.missing = const <String>[],
    this.warnings = const <String>[],
    this.sourceName = '',
  });

  final String status;
  final String barcode;
  final String name;
  final String nameAr;
  final List<String> brands;

  /// The portion the numbers are for, in grams.
  final double grams;
  final String portionBasis;

  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double sugarG;
  final double sodiumMg;

  /// Label fields the product does not carry. Never filled in from a guess.
  final List<String> missing;
  final List<String> warnings;
  final String sourceName;

  bool get found => status == 'ok' || status == 'incomplete';
  bool get isIncomplete => status == 'incomplete';
  bool get hasCalories => kcal > 0;

  /// The name to show: the Arabic one when the product has it and the app is
  /// in Arabic, otherwise whatever it does have.
  String displayName({required bool arabic}) {
    if (arabic && nameAr.trim().isNotEmpty) return nameAr.trim();
    if (name.trim().isNotEmpty) return name.trim();
    return nameAr.trim();
  }

  factory BarcodeProduct.fromJson(Map<String, dynamic> json) {
    String text(Object? value) => '${value ?? ''}'.trim();
    double number(Object? value) => value is num
        ? value.toDouble()
        : double.tryParse(text(value)) ?? 0;
    List<String> texts(Object? value) => value is List
        ? (value as List<Object?>)
              .map((Object? item) => text(item))
              .where((String item) => item.isNotEmpty)
              .toList(growable: false)
        : const <String>[];

    final Object? product = json['product'];
    final Map<String, dynamic> productMap = product is Map
        ? Map<String, dynamic>.from(product)
        : const <String, dynamic>{};
    final Object? nutrition = json['nutrition'];
    final Map<String, dynamic> nutritionMap = nutrition is Map
        ? Map<String, dynamic>.from(nutrition)
        : const <String, dynamic>{};
    final Object? portion = json['portion'];
    final Map<String, dynamic> portionMap = portion is Map
        ? Map<String, dynamic>.from(portion)
        : const <String, dynamic>{};
    final Object? provenance = json['provenance'];
    final Map<String, dynamic> provenanceMap = provenance is Map
        ? Map<String, dynamic>.from(provenance)
        : const <String, dynamic>{};

    return BarcodeProduct(
      status: text(json['status']).isEmpty ? 'not_found' : text(json['status']),
      barcode: text(json['barcode']).isEmpty
          ? text(productMap['barcode'])
          : text(json['barcode']),
      name: text(productMap['name']),
      nameAr: text(productMap['name_ar']),
      brands: texts(productMap['brands']),
      grams: number(nutritionMap['grams']).clamp(0, 100000) == 0
          ? number(portionMap['grams'])
          : number(nutritionMap['grams']),
      portionBasis: text(portionMap['basis']),
      kcal: number(nutritionMap['kcal']),
      proteinG: number(nutritionMap['protein_g']),
      carbsG: number(nutritionMap['carbs_g']),
      fatG: number(nutritionMap['fat_g']),
      sugarG: number(nutritionMap['sugar_g']),
      sodiumMg: number(nutritionMap['sodium_mg']),
      missing: texts(nutritionMap['missing']),
      warnings: texts(json['warnings']),
      sourceName: text(provenanceMap['source_name']),
    );
  }
}
