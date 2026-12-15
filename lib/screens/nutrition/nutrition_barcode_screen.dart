import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_strings.dart';
import '../../models/barcode_product.dart';
import '../../services/api/api_exception.dart';
import '../../services/barcode_lookup_repository.dart';
import '../../services/repositories.dart';
import '../../widgets/app_page_header.dart';
import 'nutrition_ui.dart';
import '../../app/app_palette.dart';

/// The barcode way into a meal.
///
/// The number goes to the AI service's `POST /api/ai/v1/barcode/lookup`. A
/// barcode is exact, so a hit fills the meal with the product's own label; a
/// miss, a label with holes or a dead connection each say what happened and
/// leave the manual entry where it was, so the code is never lost.
class NutritionBarcodeScreen extends StatefulWidget {
  const NutritionBarcodeScreen({super.key, required this.date, this.repository});

  final DateTime date;

  /// The lookup the tests hand in; the app builds the server one.
  final BarcodeLookupRepository? repository;

  @override
  State<NutritionBarcodeScreen> createState() => _NutritionBarcodeScreenState();
}

class _NutritionBarcodeScreenState extends State<NutritionBarcodeScreen> {
  late final BarcodeLookupRepository _repository =
      widget.repository ?? createBarcodeLookupRepository();

  final TextEditingController _code = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  BarcodeProduct? _product;
  bool _looking = false;
  String _error = '';

  bool get _isArabic =>
      Localizations.localeOf(context).languageCode.toLowerCase() == 'ar';

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _continueManually() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_code.text.trim());
  }

  Future<void> _lookUp() async {
    if (_looking || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _looking = true;
      _error = '';
      _product = null;
    });
    try {
      final BarcodeProduct product = await _repository.lookup(
        barcode: _code.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _looking = false;
        _product = product;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _looking = false;
        _error = _messageFor(error);
      });
    }
  }

  String _messageFor(Object error) {
    if (error is ApiException) {
      return switch (error.failure) {
        // 422: the digits themselves are wrong, which is not a server problem.
        ApiFailure.business || ApiFailure.validation =>
          tr(context, 'barcodeNotValidScanAgain'),
        ApiFailure.unauthorized => tr(context, 'healthGuideSession'),
        ApiFailure.forbidden => tr(context, 'healthGuideForbidden'),
        ApiFailure.network => tr(context, 'healthGuideNetwork'),
        ApiFailure.timeout => tr(context, 'healthGuideTimeout'),
        // The lookup itself failed upstream: Open Food Facts refused or timed out.
        ApiFailure.server => tr(context, 'barcodeLookupUnavailableNow'),
      };
    }
    return tr(context, 'healthGuideFailed');
  }

  void _addToMeal(BarcodeProduct product) {
    Navigator.of(context).pop(product);
  }

  @override
  Widget build(BuildContext context) =>
      watchAppPaletteThen(context, Theme(
    data: nutritionTheme(),
    child: Scaffold(
      appBar: AppPageHeader(title: tr(context, 'barcode')),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
        children: <Widget>[
          NutritionCard(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: nutritionPaleBlue,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: NutritionBarcodeIcon(
                            color: nutritionBlue,
                            width: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          tr(context, 'scanOrTypeTheProductBarcode'),
                          style: TextStyle(
                            color: nutritionText,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _code,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    textDirection: TextDirection.ltr,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.allow(RegExp('[0-9]')),
                      LengthLimitingTextInputFormatter(14),
                    ],
                    decoration: InputDecoration(
                      labelText: tr(context, 'barcodeNumber'),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onFieldSubmitted: (_) => _lookUp(),
                    validator: (value) => (value == null || value.trim().isEmpty)
                        ? tr(context, 'barcodeNumber')
                        : null,
                  ),
                  const SizedBox(height: 12),
                  NutritionPrimaryButton(
                    label: tr(context, 'lookUpThisBarcode'),
                    icon: Icons.search_rounded,
                    onPressed: _looking ? null : _lookUp,
                  ),
                ],
              ),
            ),
          ),
          if (_looking) ...<Widget>[
            const SizedBox(height: 14),
            _state(
              icon: Icons.hourglass_bottom_rounded,
              text: tr(context, 'barcodeLookingUp'),
            ),
          ] else if (_error.isNotEmpty) ...<Widget>[
            const SizedBox(height: 14),
            _state(
              icon: Icons.cloud_off_rounded,
              text: _error,
              actionLabel: tr(context, 'healthGuideRetry'),
              onAction: _lookUp,
            ),
          ] else if (_product != null) ..._result(_product!),
          const SizedBox(height: 14),
          NutritionPrimaryButton(
            label: tr(context, 'addCaloriesManually'),
            icon: Icons.edit_note_rounded,
            onPressed: _continueManually,
          ),
        ],
      ),
    ),
  ));

  List<Widget> _result(BarcodeProduct product) {
    if (!product.found) {
      return <Widget>[
        const SizedBox(height: 14),
        _state(
          icon: Icons.search_off_rounded,
          text: tr(context, 'barcodeNotFound'),
        ),
      ];
    }
    final String name = product.displayName(arabic: _isArabic);
    return <Widget>[
      const SizedBox(height: 14),
      NutritionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              name.isEmpty ? tr(context, 'barcodeProduct') : name,
              style: TextStyle(
                color: nutritionText,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (product.brands.isNotEmpty) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                product.brands.join(' · '),
                style: TextStyle(color: nutritionMuted, fontSize: 12.5),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              trArgs(context, 'barcodePortionLine', <String>[
                product.grams.toStringAsFixed(0),
                product.kcal.toStringAsFixed(0),
              ]),
              style: TextStyle(
                color: nutritionText,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              trArgs(context, 'barcodeMacrosLine', <String>[
                product.proteinG.toStringAsFixed(1),
                product.carbsG.toStringAsFixed(1),
                product.fatG.toStringAsFixed(1),
              ]),
              style: TextStyle(color: nutritionMuted, fontSize: 12.5),
            ),
            if (product.isIncomplete) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                tr(context, 'barcodeLabelIncomplete'),
                style: TextStyle(
                  color: nutritionFat,
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
            ],
            for (final String warning in product.warnings.take(3)) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                warning,
                style: TextStyle(
                  color: nutritionMuted,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ],
            if (product.sourceName.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                trArgs(context, 'barcodeSourceLine', <String>[
                  product.sourceName,
                ]),
                style: TextStyle(color: nutritionMuted, fontSize: 11.5),
              ),
            ],
            const SizedBox(height: 12),
            NutritionPrimaryButton(
              label: tr(context, 'addThisToTheMeal'),
              icon: Icons.add_rounded,
              onPressed: () => _addToMeal(product),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _state({
    required IconData icon,
    required String text,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return NutritionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(icon, size: 18, color: nutritionBlue),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    color: nutritionText,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
          if (actionLabel != null && onAction != null) ...<Widget>[
            const SizedBox(height: 10),
            NutritionPrimaryButton(
              label: actionLabel,
              icon: Icons.refresh_rounded,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}
