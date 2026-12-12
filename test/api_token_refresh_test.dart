import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_exception.dart';
import 'package:healthylife/services/api/api_tokens.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const ApiConfig _config = ApiConfig(
  baseUrl: 'https://api.test',
  requestTimeout: Duration(milliseconds: 500),
);

http.Response _json(Object? body, {int status = 200}) => http.Response(
  jsonEncode(body),
  status,
  headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late InMemorySecureStore secure;
  late ApiTokenStore tokens;

  setUp(() async {
    secure = InMemorySecureStore();
    SecureStore.instance = secure;
    tokens = ApiTokenStore();
    await tokens.save(
      const ApiTokens(accessToken: 'old-access', refreshToken: 'refresh-1'),
      persist: true,
    );
  });

  ApiClient buildClient(MockClientHandler handler) {
    final ApiClient bare = ApiClient(
      config: _config,
      httpClient: MockClient(handler),
    );
    return ApiClient(
      config: _config,
      readAccessToken: tokens.readAccessToken,
      refreshTokens: ApiTokenRefresher(store: tokens, client: bare).call,
      httpClient: MockClient(handler),
    );
  }

  test('a refused token is renewed once and the call is retried', () async {
    final List<http.Request> seen = <http.Request>[];
    bool refusedOnce = false;
    final ApiClient client = buildClient((http.Request request) async {
      seen.add(request);
      if (request.url.path == '/api/Auth/refresh') {
        return _json(<String, Object?>{
          'accessToken': 'new-access',
          'refreshToken': 'refresh-2',
        });
      }
      if (!refusedOnce) {
        refusedOnce = true;
        return _json(<String, Object?>{'message': 'expired'}, status: 401);
      }
      return _json(<String, Object?>{'data': <Object?>[]});
    });

    final ApiResponse response = await client.get('/api/weight');

    expect(response.statusCode, 200);
    expect(
      seen.map((http.Request item) => '${item.method} ${item.url.path}'),
      <String>['GET /api/weight', 'POST /api/Auth/refresh', 'GET /api/weight'],
    );
    final Map<String, dynamic> refreshBody =
        jsonDecode(seen[1].body) as Map<String, dynamic>;
    expect(refreshBody['refreshToken'], 'refresh-1');
    expect(seen.last.headers['authorization'], 'Bearer new-access');

    final ApiTokens? stored = await tokens.read();
    expect(stored?.accessToken, 'new-access');
    expect(stored?.refreshToken, 'refresh-2');
    // The renewed pair is saved where the session was: the secure store.
    expect(await secure.read(ApiTokenStore.storageKey), isNotNull);
  });

  test('a refused renewal signs the person out instead of looping', () async {
    int calls = 0;
    final ApiClient client = buildClient((http.Request request) async {
      if (request.url.path == '/api/Auth/refresh') {
        return _json(<String, Object?>{'message': 'invalid'}, status: 401);
      }
      calls++;
      return _json(<String, Object?>{'message': 'expired'}, status: 401);
    });

    await expectLater(
      client.get('/api/weight'),
      throwsA(
        isA<ApiException>().having(
          (ApiException error) => error.failure,
          'failure',
          ApiFailure.unauthorized,
        ),
      ),
    );
    expect(calls, 1, reason: 'one call and one renewal, never a loop');
    final ApiTokens? stored = await tokens.read();
    expect(stored?.accessToken, 'old-access');
  });

  test('no refresh token means no renewal attempt', () async {
    await tokens.save(const ApiTokens(accessToken: 'old-access'), persist: true);
    int refreshes = 0;
    final ApiClient client = buildClient((http.Request request) async {
      if (request.url.path == '/api/Auth/refresh') {
        refreshes++;
        return _json(<String, Object?>{});
      }
      return _json(<String, Object?>{'message': 'expired'}, status: 401);
    });

    await expectLater(
      client.get('/api/weight'),
      throwsA(isA<ApiException>()),
    );
    expect(refreshes, 0);
  });
}
