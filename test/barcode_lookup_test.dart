import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/models/barcode_product.dart';
import 'package:healthylife/screens/nutrition/nutrition_barcode_screen.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_exception.dart';
import 'package:healthylife/services/api/api_barcode_lookup_repository.dart';
import 'package:healthylife/services/barcode_lookup_repository.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const ApiConfig _config = ApiConfig(
  baseUrl: 'https://api.test',
  requestTimeout: Duration(milliseconds: 500),
);

ApiBarcodeLookupRepository _repository(MockClientHandler handler) =>
    ApiBarcodeLookupRepository(
      client: ApiClient(
        config: _config,
        readAccessToken: () async => 'token-123',
        httpClient: MockClient(handler),
      ),
    );

http.Response _json(Object? body, {int status = 200}) => http.Response(
  jsonEncode(body),
  status,
  headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
);

Map<String, Object?> _found({String status = 'ok'}) => <String, Object?>{
  'status': status,
  'barcode': '5449000000996',
  'product': <String, Object?>{
    'barcode': '5449000000996',
    'name': 'Coca-Cola Zero',
    'name_ar': 'كوكاكولا زيرو',
    'brands': <String>['Coca-Cola'],
  },
  'portion': <String, Object?>{'grams': 330, 'basis': 'serving_size'},
  'nutrition': <String, Object?>{
    'grams': 330,
    'kcal': 1.0,
    'protein_g': 0.0,
    'carbs_g': 0.0,
    'fat_g': 0.0,
    'sugar_g': 0.0,
    'sodium_mg': 30.0,
    'missing': <String>[],
  },
  'warnings': <String>[],
  'provenance': <String, Object?>{'source_name': 'Open Food Facts'},
};

class _FakeLookup implements BarcodeLookupRepository {
  _FakeLookup({this.product, this.error});

  final BarcodeProduct? product;
  final Object? error;
  String lastCode = '';

  @override
  Future<BarcodeProduct> lookup({required String barcode, double? grams}) async {
    lastCode = barcode;
    if (error != null) throw error!;
    return product ?? const BarcodeProduct(status: 'not_found');
  }
}

Widget _app(Widget child, {Locale locale = const Locale('ar')}) {
  AppPalette.current = AppPalette.light;
  return MaterialApp(
    locale: locale,
    localizationsDelegates: const <LocalizationsDelegate<Object>>[
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
    theme: AppTheme.of(AppPalette.light),
    home: child,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AppPalette.current = AppPalette.light;
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
  });

  group('the lookup call', () {
    test('sends the barcode and reads the product back', () async {
      late http.Request seen;
      final ApiBarcodeLookupRepository repository = _repository((
        http.Request request,
      ) async {
        seen = request;
        return _json(_found());
      });

      final BarcodeProduct product = await repository.lookup(
        barcode: '5449000000996',
      );

      expect(seen.url.path, '/api/ai/v1/barcode/lookup');
      expect(jsonDecode(seen.body), <String, Object?>{
        'barcode': '5449000000996',
      });
      expect(product.found, isTrue);
      expect(product.name, 'Coca-Cola Zero');
      expect(product.nameAr, 'كوكاكولا زيرو');
      expect(product.grams, 330);
      expect(product.kcal, 1);
      expect(product.sourceName, 'Open Food Facts');
    });

    test('a product with holes in its label is still found', () async {
      final ApiBarcodeLookupRepository repository = _repository((
        http.Request request,
      ) async => _json(<String, Object?>{
        ..._found(status: 'incomplete'),
        'nutrition': <String, Object?>{
          'grams': 100,
          'kcal': 250,
          'protein_g': 3,
          'carbs_g': 40,
          'fat_g': 8,
          'sugar_g': 0,
          'sodium_mg': 0,
          'missing': <String>['fiber', 'sugar'],
        },
        'warnings': <String>['Label is incomplete: fiber, sugar missing'],
      }));

      final BarcodeProduct product = await repository.lookup(barcode: '1');

      expect(product.found, isTrue);
      expect(product.isIncomplete, isTrue);
      expect(product.missing, <String>['fiber', 'sugar']);
      expect(product.warnings, hasLength(1));
    });

    test('a miss is an answer, not a failure', () async {
      final ApiBarcodeLookupRepository repository = _repository((
        http.Request request,
      ) async => _json(<String, Object?>{
        'status': 'not_found',
        'barcode': '123',
        'product': null,
        'nutrition': null,
      }));

      final BarcodeProduct product = await repository.lookup(barcode: '123');

      expect(product.found, isFalse);
      expect(product.hasCalories, isFalse);
    });

    test('a refused call throws so the screen can say what happened', () async {
      final ApiBarcodeLookupRepository repository = _repository((
        http.Request request,
      ) async => _json(<String, Object?>{'message': 'bad'}, status: 502));

      expect(
        () => repository.lookup(barcode: '123'),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('the barcode screen', () {
    testWidgets('a found product shows its label and hands it to the meal', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final _FakeLookup lookup = _FakeLookup(
        product: BarcodeProduct.fromJson(Map<String, dynamic>.from(_found())),
      );
      Object? popped;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (BuildContext context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    popped = await Navigator.of(context).push<Object?>(
                      MaterialPageRoute<Object?>(
                        builder: (_) => NutritionBarcodeScreen(
                          date: DateTime(2026, 12, 13),
                          repository: lookup,
                        ),
                      ),
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), '5449000000996');
      await tester.tap(find.text('ابحث عن هذا الباركود'));
      await tester.pumpAndSettle();

      expect(lookup.lastCode, '5449000000996');
      expect(find.text('كوكاكولا زيرو'), findsOneWidget);
      expect(find.textContaining('330'), findsWidgets);

      await tester.tap(find.text('أضف هذا إلى الوجبة'));
      await tester.pumpAndSettle();

      expect(popped, isA<BarcodeProduct>());
      expect((popped! as BarcodeProduct).kcal, 1);
    });

    testWidgets('a missing product leaves the manual way in place', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final _FakeLookup lookup = _FakeLookup(
        product: const BarcodeProduct(status: 'not_found'),
      );
      await tester.pumpWidget(
        _app(
          NutritionBarcodeScreen(
            date: DateTime(2026, 12, 13),
            repository: lookup,
          ),
        ),
      );
      await tester.enterText(find.byType(TextFormField), '1234567890123');
      await tester.tap(find.text('ابحث عن هذا الباركود'));
      await tester.pumpAndSettle();

      expect(find.textContaining('غير موجود في قاعدة بيانات المنتجات'), findsOneWidget);
      expect(find.text('أضف السعرات يدويًا'), findsOneWidget);
    });

    testWidgets('a dead connection says so and offers a retry', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final _FakeLookup lookup = _FakeLookup(
        error: ApiException(failure: ApiFailure.network),
      );
      await tester.pumpWidget(
        _app(
          NutritionBarcodeScreen(
            date: DateTime(2026, 12, 13),
            repository: lookup,
          ),
        ),
      );
      await tester.enterText(find.byType(TextFormField), '5449000000996');
      await tester.tap(find.text('ابحث عن هذا الباركود'));
      await tester.pumpAndSettle();

      expect(find.textContaining('لا يوجد اتصال بالسيرفر'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
    });

    testWidgets('wrong digits are called out, not blamed on the server', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final _FakeLookup lookup = _FakeLookup(
        error: ApiException(failure: ApiFailure.business, statusCode: 422),
      );
      await tester.pumpWidget(
        _app(
          NutritionBarcodeScreen(
            date: DateTime(2026, 12, 13),
            repository: lookup,
          ),
        ),
      );
      await tester.enterText(find.byType(TextFormField), '123');
      await tester.tap(find.text('ابحث عن هذا الباركود'));
      await tester.pumpAndSettle();

      expect(find.textContaining('ليست باركود صحيحاً'), findsOneWidget);
    });
  });
}
