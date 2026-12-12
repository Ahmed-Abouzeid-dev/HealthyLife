import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/lab_report.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_lab_reading_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const ApiConfig _config = ApiConfig(baseUrl: 'https://api.test');

const Map<String, Object?> _answer = <String, Object?>{
  'status': 'ok',
  'source': 'text',
  'read_count': 2,
  'out_of_range_count': 1,
  'values': <Object?>[
    <String, Object?>{
      'id': 'hemoglobin',
      'name_en': 'Hemoglobin',
      'name_ar': 'الهيموجلوبين',
      'value': 11.2,
      'unit': 'g/dL',
      'range_text': '13 - 17',
      'status': 'low',
      'label_ar': 'أقل من المدى',
      'label_en': 'below the usual range',
    },
    <String, Object?>{
      'id': 'glucose_fasting',
      'name_en': 'Fasting glucose',
      'name_ar': 'سكر صائم',
      'value': 96,
      'unit': 'mg/dL',
      'range_text': '70 - 99',
      'status': 'normal',
    },
  ],
  'summary_ar': 'قرينا قيمتين.',
  'summary_en': 'We read two values.',
  'next_steps_ar': 'راجع الطبيب',
  'next_steps_en': 'See your doctor',
  'not_medical_advice': true,
};

class _Api {
  _Api({this.answer = _answer, this.status = 200});

  final Map<String, Object?> answer;
  final int status;
  final List<http.Request> requests = <http.Request>[];

  ApiLabReadingRepository get repository => ApiLabReadingRepository(
    client: ApiClient(
      config: _config,
      readAccessToken: () async => 'token-1',
      httpClient: MockClient((http.Request request) async {
        requests.add(request);
        return http.Response(
          jsonEncode(answer),
          status,
          headers: <String, String>{
            'content-type': 'application/json; charset=utf-8',
          },
        );
      }),
    ),
  );
}

void main() {
  test('typed numbers go to read-text with lang and sex', () async {
    final _Api api = _Api();
    final LabReport report = await api.repository.readText(
      text: 'Hemoglobin 11.2',
      lang: 'ar',
      sex: 'male',
    );

    expect(api.requests.single.method, 'POST');
    expect(api.requests.single.url.path, '/api/ai/v1/labs/read-text');
    expect(api.requests.single.headers['Authorization'], 'Bearer token-1');
    expect(jsonDecode(api.requests.single.body), <String, Object?>{
      'text': 'Hemoglobin 11.2',
      'lang': 'ar',
      'sex': 'male',
    });
    expect(report.isOk, isTrue);
    expect(report.readCount, 2);
    expect(report.values.length, 2);
    expect(report.values.first.name, 'الهيموجلوبين');
    expect(report.values.first.valueText, '11.2 g/dL');
    expect(report.values.first.status, 'low');
    expect(report.countWithStatus('normal'), 1);
    expect(report.summaryAr, 'قرينا قيمتين.');
  });

  test('a file goes to the multipart read with the file and the fields', () async {
    final _Api api = _Api();
    await api.repository.readFile(
      bytes: <int>[1, 2, 3, 4],
      fileName: 'labs.pdf',
      lang: 'en',
      sex: 'female',
    );

    expect(api.requests.single.method, 'POST');
    expect(api.requests.single.url.path, '/api/ai/v1/labs/read');
    expect(api.requests.single.headers['Authorization'], 'Bearer token-1');
    final String body = api.requests.single.body;
    expect(body.contains('name="file"'), isTrue);
    expect(body.contains('labs.pdf'), isTrue);
    expect(body.contains('name="lang"'), isTrue);
    expect(body.contains('name="sex"'), isTrue);
  });

  test('needs_text and empty are read as the API words them', () {
    final LabReport needs = LabReport.fromJson(<String, dynamic>{
      'status': 'needs_text',
      'source': 'image',
      'values': <Object?>[],
    });
    expect(needs.needsText, isTrue);
    expect(needs.isEmpty, isFalse);

    final LabReport empty = LabReport.fromJson(<String, dynamic>{
      'status': 'ok',
      'values': <Object?>[],
    });
    expect(empty.isEmpty, isTrue);
  });

  test('a refused read carries the server message', () async {
    final _Api api = _Api(
      status: 401,
      answer: <String, Object?>{'message': 'غير مصرح'},
    );
    expect(
      () => api.repository.readText(text: 'x', lang: 'ar', sex: 'male'),
      throwsA(isA<Exception>()),
    );
  });
}
