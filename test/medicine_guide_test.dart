import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/medicine_guide.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_medicine_guide_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const ApiConfig _config = ApiConfig(
  baseUrl: 'https://api.test',
  requestTimeout: Duration(milliseconds: 500),
);

ApiMedicineGuideRepository _repository(MockClientHandler handler) =>
    ApiMedicineGuideRepository(
      client: ApiClient(
        config: _config,
        readAccessToken: () async => 'token-123',
        httpClient: MockClient(handler),
      ),
    );

http.Response _json(Map<String, Object?> body) => http.Response(
  jsonEncode(body),
  200,
  headers: <String, String>{
    'content-type': 'application/json; charset=utf-8',
  },
);

void main() {
  test('asks for a symptom and reads the options back', () async {
    late http.Request seen;
    final ApiMedicineGuideRepository repository = _repository((
      http.Request request,
    ) async {
      seen = request;
      return _json(<String, Object?>{
        'status': 'ok',
        'match': 'exact',
        'needs': <Object?>[
          <String, Object?>{
            'id': 'headache',
            'title_ar': 'صداع',
            'title_en': 'Headache',
            'note_ar': 'ابدأ بالراحة والمية',
            'note_en': 'Start with rest and water',
            'doctor_if_ar': <String>['الصداع مستمر أكتر من 3 أيام'],
            'doctor_if_en': <String>['The headache lasts more than 3 days'],
            'options': <Object?>[
              <String, Object?>{
                'generic_ar': 'باراسيتامول',
                'generic_en': 'Paracetamol',
                'brands': <String>['Panadol'],
                'form_ar': 'أقراص',
                'form_en': 'Tablets',
                'uses_ar': 'لتخفيف الألم',
                'uses_en': 'For pain relief',
                'cautions_ar': 'لا تتجاوز الجرعة المكتوبة',
                'cautions_en': 'Do not exceed the printed dose',
                'otc': true,
                'self_care': false,
              },
            ],
          },
        ],
        'safety_ar': 'الدليل لا يصف دواءً',
        'safety_en': 'The guide does not prescribe',
        'no_doses': true,
      });
    });

    final MedicineGuideResult result = await repository.guide(
      query: 'صداع',
      lang: 'ar',
    );

    expect(seen.url.path, '/api/ai/v1/medicines/guide');
    expect(seen.method, 'POST');
    expect(seen.headers['authorization'], 'Bearer token-123');
    expect(jsonDecode(seen.body), <String, Object?>{'query': 'صداع', 'lang': 'ar'});

    expect(result.status, 'ok');
    expect(result.hasOptions, isTrue);
    expect(result.needs.single.titleAr, 'صداع');
    expect(result.needs.single.options.single.genericEn, 'Paracetamol');
    expect(result.needs.single.options.single.brands, <String>['Panadol']);
    expect(result.needs.single.options.single.cautionsAr, 'لا تتجاوز الجرعة المكتوبة');
    expect(result.needs.single.doctorIfAr, <String>['الصداع مستمر أكتر من 3 أيام']);
    expect(result.safetyAr, 'الدليل لا يصف دواءً');
  });

  test('a prescription question comes back as a referral', () async {
    final ApiMedicineGuideRepository repository = _repository((
      http.Request request,
    ) async {
      return _json(<String, Object?>{
        'status': 'referral',
        'needs': <Object?>[],
        'referral_ar': 'الحالة دي محتاجة طبيب',
        'referral_en': 'This needs a doctor',
        'doctor_advice_ar': 'الطبيب يحدد الدوا',
        'doctor_advice_en': 'A doctor sets the medicine',
      });
    });

    final MedicineGuideResult result = await repository.guide(
      query: 'مضاد حيوي',
      lang: 'ar',
    );

    expect(result.isReferral, isTrue);
    expect(result.hasOptions, isFalse);
    expect(result.referralAr, 'الحالة دي محتاجة طبيب');
    expect(result.doctorAdviceEn, 'A doctor sets the medicine');
  });

  test('no match keeps the message and the suggestions', () async {
    final ApiMedicineGuideRepository repository = _repository((
      http.Request request,
    ) async {
      return _json(<String, Object?>{
        'status': 'no_match',
        'needs': <Object?>[],
        'message_ar': 'مش لاقي الحالة دي',
        'message_en': 'No exact match',
        'suggestions': <Object?>[
          <String, Object?>{'id': 'cold', 'title_ar': 'برد', 'title_en': 'Cold'},
        ],
      });
    });

    final MedicineGuideResult result = await repository.guide(
      query: 'حاجة غريبة',
      lang: 'ar',
    );

    expect(result.status, 'no_match');
    expect(result.messageAr, 'مش لاقي الحالة دي');
    expect(result.suggestions.single.id, 'cold');
  });

  test('topics are read from the needs endpoint', () async {
    late http.Request seen;
    final ApiMedicineGuideRepository repository = _repository((
      http.Request request,
    ) async {
      seen = request;
      return _json(<String, Object?>{
        'needs': <Object?>[
          <String, Object?>{
            'id': 'cold',
            'title_ar': 'برد',
            'title_en': 'Cold',
            'category': 'respiratory',
          },
          <String, Object?>{'id': '', 'title_ar': '', 'title_en': ''},
        ],
        'categories': <Object?>[],
      });
    });

    final List<MedicineTopic> topics = await repository.topics();

    expect(seen.url.path, '/api/ai/v1/medicines/needs');
    expect(topics, hasLength(1));
    expect(topics.single.titleAr, 'برد');
    expect(topics.single.category, 'respiratory');
  });

  test('a refused call throws so the screen can show the error state', () async {
    final ApiMedicineGuideRepository repository = _repository((
      http.Request request,
    ) async => http.Response('{"message":"no"}', 401, headers: <String, String>{
      'content-type': 'application/json; charset=utf-8',
    }));

    expect(
      () => repository.guide(query: 'صداع', lang: 'ar'),
      throwsA(isA<Exception>()),
    );
  });
}
