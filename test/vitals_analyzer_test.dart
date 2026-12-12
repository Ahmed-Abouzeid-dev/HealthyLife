import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/vitals_assessment.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_vitals_analyzer.dart';
import 'package:healthylife/services/vitals_analyzer.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const ApiConfig _config = ApiConfig(
  baseUrl: 'https://api.test',
  requestTimeout: Duration(milliseconds: 500),
);

ApiVitalsAnalyzer _analyzer(MockClientHandler handler) => ApiVitalsAnalyzer(
  client: ApiClient(
    config: _config,
    readAccessToken: () async => 'token-123',
    httpClient: MockClient(handler),
  ),
);

void main() {
  test('sends the tapped reading with the language and reads the answer',
      () async {
    late http.Request seen;
    final ApiVitalsAnalyzer analyzer = _analyzer((http.Request request) async {
      seen = request;
      return http.Response(
        jsonEncode(<String, Object?>{
          'status': 'ok',
          'headline_ar': 'ضغطك مرتفع قليلاً',
          'headline_en': 'Your pressure is slightly high',
          'metrics': <Object?>[
            <String, Object?>{
              'kind': 'blood_pressure',
              'category': <String, Object?>{
                'key': 'elevated',
                'label_ar': 'مرتفع قليلاً',
                'label_en': 'Slightly high',
                'severity': 'watch',
              },
              'summary_ar': 'قراءة واحدة فوق المعدل',
              'summary_en': 'One reading above range',
            },
          ],
          'attention_ar': <String>['قلل الملح', 'تابع القياس أسبوعياً'],
          'attention_en': <String>['Cut down on salt', 'Measure again weekly'],
          'needs_doctor_now': false,
        }),
        200,
        headers: <String, String>{
          'content-type': 'application/json; charset=utf-8',
        },
      );
    });

    final VitalsAssessment result = await analyzer.analyze(
      readings: <VitalReadingInput>[
        VitalReadingInput.pressure(
          date: DateTime(2026, 12, 10),
          systolic: 138,
          diastolic: 88,
        ),
      ],
      lang: 'ar',
      heightCm: 178,
    );

    expect(seen.url.path, '/api/ai/v1/vitals/analyze');
    expect(seen.method, 'POST');
    expect(seen.headers['authorization'], 'Bearer token-123');
    final Map<String, dynamic> body =
        jsonDecode(seen.body) as Map<String, dynamic>;
    expect(body['lang'], 'ar');
    expect(body['height_cm'], 178);
    final List<dynamic> readings = body['readings'] as List<dynamic>;
    expect(readings, hasLength(1));
    expect(readings.first, <String, Object?>{
      'kind': 'blood_pressure',
      'date': '2026-12-10',
      'systolic': 138,
      'diastolic': 88,
    });

    expect(result.status, 'ok');
    expect(result.categoryAr, 'مرتفع قليلاً');
    expect(result.categoryKey, 'elevated');
    expect(result.severity, 'watch');
    expect(result.attentionAr, <String>['قلل الملح', 'تابع القياس أسبوعياً']);
    expect(result.needsDoctorNow, isFalse);
    expect(result.isEmpty, isFalse);
  });

  test('sends sugar with its context and weight without one', () async {
    late http.Request seen;
    final ApiVitalsAnalyzer analyzer = _analyzer((http.Request request) async {
      seen = request;
      return http.Response(
        jsonEncode(<String, Object?>{'status': 'empty'}),
        200,
        headers: <String, String>{
          'content-type': 'application/json; charset=utf-8',
        },
      );
    });

    final VitalsAssessment result = await analyzer.analyze(
      readings: <VitalReadingInput>[
        VitalReadingInput.sugar(
          date: DateTime(2026, 12, 11),
          value: 132,
          context: 'fasting',
        ),
        VitalReadingInput.weight(date: DateTime(2026, 12, 12), value: 74.5),
      ],
      lang: 'en',
    );

    final Map<String, dynamic> body =
        jsonDecode(seen.body) as Map<String, dynamic>;
    final List<dynamic> readings = body['readings'] as List<dynamic>;
    expect(readings[0], <String, Object?>{
      'kind': 'blood_sugar',
      'date': '2026-12-11',
      'value': 132,
      'context': 'fasting',
    });
    expect(readings[1], <String, Object?>{
      'kind': 'weight',
      'date': '2026-12-12',
      'value': 74.5,
    });
    expect(body.containsKey('height_cm'), isFalse);
    expect(result.status, 'empty');
    expect(result.isEmpty, isTrue);
  });

  test('a crisis reading keeps its doctor warning', () async {
    final ApiVitalsAnalyzer analyzer = _analyzer((http.Request request) async {
      return http.Response(
        jsonEncode(<String, Object?>{
          'status': 'ok',
          'headline_ar': 'ضغط مرتفع جداً',
          'metrics': <Object?>[
            <String, Object?>{
              'category': <String, Object?>{
                'key': 'crisis',
                'label_ar': 'مرتفع جداً',
                'severity': 'critical',
              },
            },
          ],
          'needs_doctor_now': true,
        }),
        200,
        headers: <String, String>{
          'content-type': 'application/json; charset=utf-8',
        },
      );
    });

    final VitalsAssessment result = await analyzer.analyze(
      readings: <VitalReadingInput>[
        VitalReadingInput.pressure(
          date: DateTime(2026, 12, 12),
          systolic: 185,
          diastolic: 122,
        ),
      ],
      lang: 'ar',
    );

    expect(result.needsDoctorNow, isTrue);
    expect(result.severity, 'critical');
    expect(result.headlineAr, 'ضغط مرتفع جداً');
  });
}
